package com.ais.marketbackend.cuentasporpagar.api.dtos.requests;

import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;

public record RegistrarPagoRequest(
        @NotNull(message = "El monto es obligatorio")
        @Positive(message = "El monto debe ser mayor que cero")
        @Digits(integer = 10, fraction = 2, message = "El monto no puede tener más de 2 decimales")
        BigDecimal monto,
        // Opcional. Con ella el pago es idempotente (doble clic, respuesta perdida).
        @Size(max = 100, message = "El correlationId no puede exceder 100 caracteres")
        String correlationId) {
}
