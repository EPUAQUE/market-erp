package com.ais.marketbackend.ventas.api.dtos.responses;

import java.time.Instant;

/** Una venta offline descartada, tal como quedó en la auditoría. */
public record VentaDescartadaResponse(
        Long id, Instant fecha, String usuario, String correlationId, String detalle) {
}
