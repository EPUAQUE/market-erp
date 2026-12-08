package com.ais.marketbackend.ventas.api.dtos.requests;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;

/** Una línea de la venta offline descartada, tal como la tenía la app — solo informativa. */
public record LineaDescartadaRequest(
        @NotNull(message = "El producto es obligatorio") Long productoId,
        @NotBlank(message = "El nombre del producto es obligatorio")
        @Size(max = 200, message = "El nombre no puede superar 200 caracteres")
        String nombre,
        @NotNull(message = "La cantidad es obligatoria") BigDecimal cantidad,
        @NotNull(message = "El precio unitario es obligatorio") BigDecimal precioUnitario) {
}
