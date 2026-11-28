package com.ais.marketbackend.productos.application.services.impl;

import com.ais.marketbackend.productos.application.dtos.AltaRapidaResultado;
import com.ais.marketbackend.productos.application.dtos.ConsultaCodigoBarras;
import com.ais.marketbackend.productos.application.dtos.DatosProductoExterno;
import com.ais.marketbackend.productos.application.dtos.PrecioTiendaGrupo;
import com.ais.marketbackend.productos.application.dtos.ProductoResumen;
import com.ais.marketbackend.productos.application.dtos.ProductoTiendaResumen;
import com.ais.marketbackend.productos.application.services.interfaces.CatalogoExternoProductos;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoAltaRapidaService;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoService;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoTiendaService;
import com.ais.marketbackend.seguridad.application.services.interfaces.AutorizacionTiendaService;
import com.ais.marketbackend.tiendas.application.dtos.TiendaResumen;
import com.ais.marketbackend.tiendas.application.services.interfaces.TiendaService;
import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ProductoAltaRapidaServiceImpl implements ProductoAltaRapidaService {

    private final ProductoService productoService;
    private final ProductoTiendaService productoTiendaService;
    private final CatalogoExternoProductos catalogoExterno;
    private final AutorizacionTiendaService autorizacionTiendaService;
    private final TiendaService tiendaService;
    private final BigDecimal margenSugerido;

    public ProductoAltaRapidaServiceImpl(
            ProductoService productoService, ProductoTiendaService productoTiendaService,
            CatalogoExternoProductos catalogoExterno, AutorizacionTiendaService autorizacionTiendaService,
            TiendaService tiendaService,
            @Value("${app.alta-rapida.margen-sugerido:0.30}") BigDecimal margenSugerido) {
        this.productoService = productoService;
        this.productoTiendaService = productoTiendaService;
        this.catalogoExterno = catalogoExterno;
        this.autorizacionTiendaService = autorizacionTiendaService;
        this.tiendaService = tiendaService;
        this.margenSugerido = margenSugerido;
    }

    /**
     * Sin {@code @Transactional} a propósito: la llamada al catálogo externo
     * puede tardar segundos y no debe retener una conexión de BD mientras tanto.
     */
    @Override
    public ConsultaCodigoBarras consultar(String codigoBarras, Long tiendaId) {
        autorizacionTiendaService.exigirAcceso(tiendaId);
        String codigo = codigoBarras == null ? "" : codigoBarras.trim();
        Optional<ProductoResumen> existente = productoService.buscarPorCodigoBarras(codigo);
        if (existente.isPresent()) {
            ProductoTiendaResumen configuracion =
                    productoTiendaService.obtener(existente.get().id(), tiendaId).orElse(null);
            List<PrecioTiendaGrupo> preciosGrupo = configuracion == null
                    ? preciosEnOtrasTiendasDelGrupo(existente.get().id(), tiendaId)
                    : List.of();
            return new ConsultaCodigoBarras(existente.get(), configuracion, null, preciosGrupo, margenSugerido);
        }
        DatosProductoExterno sugerencia = catalogoExterno.buscar(codigo).orElse(null);
        return new ConsultaCodigoBarras(null, null, sugerencia, List.of(), margenSugerido);
    }

    @Override
    public String siguienteCodigoInterno() {
        return productoService.siguienteCodigoBarrasInterno();
    }

    /**
     * Mismo alcance que la consulta de existencias por grupo
     * ({@code InventarioService.listarExistenciaPorGrupo}): {@code tiendaId} ya se
     * validó y las tiendas hermanas se resuelven por su grupo, aunque el usuario no
     * las tenga en su alcance individual. Solo configuraciones activas y vendibles.
     */
    private List<PrecioTiendaGrupo> preciosEnOtrasTiendasDelGrupo(Long productoId, Long tiendaId) {
        TiendaResumen tienda = tiendaService.obtener(tiendaId);
        if (tienda.grupoId() == null) {
            return List.of();
        }
        return tiendaService.listarPorGrupo(tienda.grupoId()).stream()
                .filter(t -> !t.id().equals(tiendaId))
                .flatMap(t -> productoTiendaService.obtener(productoId, t.id())
                        .filter(pt -> pt.activo() && pt.permitirVenta())
                        .map(pt -> new PrecioTiendaGrupo(t.id(), t.nombre(), pt.precioVenta()))
                        .stream())
                .toList();
    }

    @Override
    @Transactional
    public AltaRapidaResultado crear(
            String codigoInterno, String codigoBarras, String nombre, String descripcionCorta, Long categoriaId,
            Long marcaId, Long unidadMedidaId, String imagenUrl, Long tiendaId, BigDecimal precioVenta) {
        // Validar alcance ANTES de crear — no crear un producto huérfano para luego fallar.
        if (precioVenta != null) {
            autorizacionTiendaService.exigirAcceso(tiendaId);
        }
        ProductoResumen producto = productoService.crear(
                codigoInterno.trim(), vacioANull(codigoBarras), nombre.trim(), null, vacioANull(descripcionCorta),
                categoriaId, marcaId, unidadMedidaId, vacioANull(imagenUrl));
        if (precioVenta == null) {
            return new AltaRapidaResultado(producto, null);
        }
        ProductoTiendaResumen configuracion = productoTiendaService.asignar(
                producto.id(), tiendaId, precioVenta, BigDecimal.ZERO, BigDecimal.ZERO, true, true);
        return new AltaRapidaResultado(producto, configuracion);
    }

    private static String vacioANull(String valor) {
        return valor == null || valor.isBlank() ? null : valor.trim();
    }
}
