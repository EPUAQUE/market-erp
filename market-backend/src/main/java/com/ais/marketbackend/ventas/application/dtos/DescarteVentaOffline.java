package com.ais.marketbackend.ventas.application.dtos;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

public record DescarteVentaOffline(
        String correlationId,
        BigDecimal total,
        String metodoPago,
        Instant creadaEn,
        Instant descartadaEn,
        String motivo,
        List<Linea> lineas) {

    public record Linea(Long productoId, String nombre, BigDecimal cantidad, BigDecimal precioUnitario) {
    }
}
