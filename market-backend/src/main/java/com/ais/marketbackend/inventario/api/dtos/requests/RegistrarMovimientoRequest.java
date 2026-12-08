package com.ais.marketbackend.inventario.api.dtos.requests;

import com.ais.marketbackend.inventario.domain.model.TipoMovimiento;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import java.math.BigDecimal;

public record RegistrarMovimientoRequest(
        @NotNull(message = "El producto es obligatorio") Long productoId,

        @NotNull(message = "La cantidad es obligatoria")
        @Positive(message = "La cantidad debe ser mayor que cero")
        @Digits(integer = 8, fraction = 4, message = "La cantidad admite hasta 4 decimales")
        BigDecimal cantidad,

        @NotNull(message = "El costo unitario es obligatorio")
        @DecimalMin(value = "0", message = "El costo unitario no puede ser negativo")
        @Digits(integer = 10, fraction = 2, message = "El costo unitario no puede tener más de 2 decimales")
        BigDecimal costoUnitario,

        @NotNull(message = "El tipo de movimiento es obligatorio") TipoMovimiento tipoMovimiento) {
}
