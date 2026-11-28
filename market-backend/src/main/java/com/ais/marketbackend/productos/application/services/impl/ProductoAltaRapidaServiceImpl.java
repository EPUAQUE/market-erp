package com.ais.marketbackend.productos.application.services.impl;

import com.ais.marketbackend.productos.application.dtos.AltaRapidaResultado;
import com.ais.marketbackend.productos.application.dtos.ConsultaCodigoBarras;
import com.ais.marketbackend.productos.application.dtos.DatosProductoExterno;
import com.ais.marketbackend.productos.application.dtos.ProductoResumen;
import com.ais.marketbackend.productos.application.dtos.ProductoTiendaResumen;
import com.ais.marketbackend.productos.application.services.interfaces.CatalogoExternoProductos;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoAltaRapidaService;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoService;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoTiendaService;
import com.ais.marketbackend.seguridad.application.services.interfaces.AutorizacionTiendaService;
import java.math.BigDecimal;
import java.util.Optional;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ProductoAltaRapidaServiceImpl implements ProductoAltaRapidaService {

    private final ProductoService productoService;
    private final ProductoTiendaService productoTiendaService;
    private final CatalogoExternoProductos catalogoExterno;
    private final AutorizacionTiendaService autorizacionTiendaService;

    public ProductoAltaRapidaServiceImpl(
            ProductoService productoService, ProductoTiendaService productoTiendaService,
            CatalogoExternoProductos catalogoExterno, AutorizacionTiendaService autorizacionTiendaService) {
        this.productoService = productoService;
        this.productoTiendaService = productoTiendaService;
        this.catalogoExterno = catalogoExterno;
        this.autorizacionTiendaService = autorizacionTiendaService;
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
            return new ConsultaCodigoBarras(existente.get(), configuracion, null);
        }
        DatosProductoExterno sugerencia = catalogoExterno.buscar(codigo).orElse(null);
        return new ConsultaCodigoBarras(null, null, sugerencia);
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
