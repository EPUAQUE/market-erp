package com.ais.marketbackend.ventas.api.controllers;

import com.ais.marketbackend.auditoria.application.dtos.AuditEventResumen;
import com.ais.marketbackend.seguridad.application.services.interfaces.UsuarioService;
import com.ais.marketbackend.seguridad.infrastructure.security.RequiresPermission;
import com.ais.marketbackend.shared.api.PaginacionParams;
import com.ais.marketbackend.shared.responses.PaginaResponse;
import com.ais.marketbackend.ventas.api.dtos.requests.DescarteVentaOfflineRequest;
import com.ais.marketbackend.ventas.api.dtos.responses.VentaDescartadaResponse;
import com.ais.marketbackend.ventas.application.dtos.DescarteVentaOffline;
import com.ais.marketbackend.ventas.application.services.interfaces.VentaDescartadaOfflineService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * La app avisa acá cuando alguien descarta una venta offline que no pudo
 * sincronizar, para que no desaparezca sin rastro. Mismo permiso que crear una
 * venta: quien pudo venderla es quien la descarta. El listado usa un permiso propio
 * ({@code VENTAS_DESCARTADAS_VER}) para que el encargado vea las de su tienda sin
 * tener acceso a toda la auditoría.
 */
@RestController
@RequestMapping("/api/v1/ventas/tiendas/{tiendaId}/descartadas-offline")
@RequiredArgsConstructor
public class VentaDescartadaOfflineController {

    private final VentaDescartadaOfflineService service;
    private final UsuarioService usuarioService;

    @GetMapping
    @RequiresPermission("VENTAS_DESCARTADAS_VER")
    public ResponseEntity<PaginaResponse<VentaDescartadaResponse>> listar(
            @PathVariable Long tiendaId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "" + PaginacionParams.TAMANO_DEFECTO) int size) {
        var pagina = service.listar(
                tiendaId, PaginacionParams.normalizarPagina(page), PaginacionParams.normalizarTamano(size));
        return ResponseEntity.ok(PaginaResponse.de(pagina, VentaDescartadaOfflineController::toResponse));
    }

    @PostMapping
    @RequiresPermission("VENTAS_CREAR")
    public ResponseEntity<Void> registrar(
            @PathVariable Long tiendaId, @Valid @RequestBody DescarteVentaOfflineRequest request,
            Authentication authentication) {
        Long actorId = usuarioService.obtenerPorUsername(authentication.getName()).id();
        service.registrar(tiendaId, actorId, authentication.getName(), new DescarteVentaOffline(
                request.correlationId(), request.total(), request.metodoPago(), request.creadaEn(),
                request.descartadaEn(), request.motivo(),
                request.lineas().stream()
                        .map(l -> new DescarteVentaOffline.Linea(
                                l.productoId(), l.nombre(), l.cantidad(), l.precioUnitario()))
                        .toList()));
        return ResponseEntity.noContent().build();
    }

    private static VentaDescartadaResponse toResponse(AuditEventResumen evento) {
        return new VentaDescartadaResponse(
                evento.id(), evento.fecha(), evento.actorUsername(), evento.correlationId(), evento.detalle());
    }
}
