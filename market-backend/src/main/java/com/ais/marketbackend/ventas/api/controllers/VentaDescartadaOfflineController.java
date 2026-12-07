package com.ais.marketbackend.ventas.api.controllers;

import com.ais.marketbackend.seguridad.application.services.interfaces.UsuarioService;
import com.ais.marketbackend.seguridad.infrastructure.security.RequiresPermission;
import com.ais.marketbackend.ventas.api.dtos.requests.DescarteVentaOfflineRequest;
import com.ais.marketbackend.ventas.application.dtos.DescarteVentaOffline;
import com.ais.marketbackend.ventas.application.services.interfaces.VentaDescartadaOfflineService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * La app avisa acá cuando alguien descarta una venta offline que no pudo
 * sincronizar, para que no desaparezca sin rastro. Mismo permiso que crear una
 * venta: quien pudo venderla es quien la descarta. Se consulta en la auditoría
 * ({@code GET /api/v1/auditoria/tiendas/{id}?accion=VENTA_OFFLINE_DESCARTADA}).
 */
@RestController
@RequestMapping("/api/v1/ventas/tiendas/{tiendaId}/descartadas-offline")
@RequiredArgsConstructor
public class VentaDescartadaOfflineController {

    private final VentaDescartadaOfflineService service;
    private final UsuarioService usuarioService;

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
}
