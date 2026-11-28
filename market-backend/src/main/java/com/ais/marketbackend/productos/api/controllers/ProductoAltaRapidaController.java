package com.ais.marketbackend.productos.api.controllers;

import com.ais.marketbackend.productos.api.dtos.requests.AltaRapidaProductoRequest;
import com.ais.marketbackend.productos.api.dtos.responses.AltaRapidaProductoResponse;
import com.ais.marketbackend.productos.api.dtos.responses.CodigoInternoResponse;
import com.ais.marketbackend.productos.api.dtos.responses.ConsultaCodigoBarrasResponse;
import com.ais.marketbackend.productos.api.dtos.responses.PrecioTiendaGrupoResponse;
import com.ais.marketbackend.productos.api.dtos.responses.SugerenciaProductoResponse;
import com.ais.marketbackend.productos.api.mappers.ProductoApiMapper;
import com.ais.marketbackend.productos.api.mappers.ProductoTiendaApiMapper;
import com.ais.marketbackend.productos.application.dtos.AltaRapidaResultado;
import com.ais.marketbackend.productos.application.dtos.ConsultaCodigoBarras;
import com.ais.marketbackend.productos.application.dtos.DatosProductoExterno;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoAltaRapidaService;
import com.ais.marketbackend.seguridad.infrastructure.security.RequiresPermission;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Alta rápida por escaneo (app Flutter). Ambos endpoints exigen
 * {@code PRODUCTOS_CREAR}: la consulta dispara una llamada a un servicio
 * externo (Open Food Facts) y no tiene sentido para quien no puede crear.
 */
@RestController
@RequestMapping("/api/v1/productos/alta-rapida")
@RequiredArgsConstructor
public class ProductoAltaRapidaController {

    private final ProductoAltaRapidaService altaRapidaService;
    private final ProductoApiMapper productoMapper;
    private final ProductoTiendaApiMapper productoTiendaMapper;

    @GetMapping("/consulta")
    @RequiresPermission("PRODUCTOS_CREAR")
    public ResponseEntity<ConsultaCodigoBarrasResponse> consultar(
            @RequestParam String codigoBarras, @RequestParam Long tiendaId) {
        ConsultaCodigoBarras consulta = altaRapidaService.consultar(codigoBarras, tiendaId);
        return ResponseEntity.ok(new ConsultaCodigoBarrasResponse(
                consulta.existente() == null ? null : productoMapper.toResponse(consulta.existente()),
                consulta.configuracionTienda() == null
                        ? null : productoTiendaMapper.toResponse(consulta.configuracionTienda()),
                toResponse(consulta.sugerencia()),
                consulta.preciosGrupo().stream()
                        .map(p -> new PrecioTiendaGrupoResponse(
                                p.tiendaId(), p.tiendaNombre(), p.precioVenta().toPlainString()))
                        .toList(),
                consulta.margenSugerido().toPlainString()));
    }

    /** Código EAN-13 interno ("20…") libre, para un producto que no trae código de barras. */
    @GetMapping("/codigo-interno-siguiente")
    @RequiresPermission("PRODUCTOS_CREAR")
    public ResponseEntity<CodigoInternoResponse> siguienteCodigoInterno() {
        return ResponseEntity.ok(new CodigoInternoResponse(altaRapidaService.siguienteCodigoInterno()));
    }

    @PostMapping
    @RequiresPermission("PRODUCTOS_CREAR")
    public ResponseEntity<AltaRapidaProductoResponse> crear(@Valid @RequestBody AltaRapidaProductoRequest request) {
        AltaRapidaResultado resultado = altaRapidaService.crear(
                request.codigoInterno(), request.codigoBarras(), request.nombre(), request.descripcionCorta(),
                request.categoriaId(), request.marcaId(), request.unidadMedidaId(), request.imagenUrl(),
                request.tiendaId(), request.precioVenta());
        return ResponseEntity.status(HttpStatus.CREATED).body(new AltaRapidaProductoResponse(
                productoMapper.toResponse(resultado.producto()),
                resultado.configuracionTienda() == null
                        ? null : productoTiendaMapper.toResponse(resultado.configuracionTienda())));
    }

    private static SugerenciaProductoResponse toResponse(DatosProductoExterno datos) {
        return datos == null ? null : new SugerenciaProductoResponse(
                datos.nombre(), datos.marca(), datos.cantidad(), datos.imagenUrl(), datos.fuente());
    }
}
