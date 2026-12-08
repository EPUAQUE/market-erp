package com.ais.marketbackend.ventas.api.dtos.requests;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

/**
 * Lo que la app sabía de una venta creada sin conexión que nunca llegó al backend y
 * que alguien descartó a mano (ver {@code VentaDescartadaOfflineController}).
 */
public record DescarteVentaOfflineRequest(
        @NotBlank(message = "El correlationId es obligatorio")
        @Size(max = 100, message = "El correlationId no puede superar 100 caracteres")
        String correlationId,
        @NotNull(message = "El total es obligatorio") BigDecimal total,
        @NotBlank(message = "El método de pago es obligatorio")
        @Size(max = 20, message = "El método de pago no puede superar 20 caracteres")
        String metodoPago,
        @NotNull(message = "La fecha de creación es obligatoria") Instant creadaEn,
        @NotNull(message = "La fecha de descarte es obligatoria") Instant descartadaEn,
        @Size(max = 500, message = "El motivo no puede superar 500 caracteres") String motivo,
        @NotEmpty(message = "La venta debe tener al menos una línea")
        @Size(max = 200, message = "La venta no puede tener más de 200 líneas")
        List<@Valid LineaDescartadaRequest> lineas) {
}
