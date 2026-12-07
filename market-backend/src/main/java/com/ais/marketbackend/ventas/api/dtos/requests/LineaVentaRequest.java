package com.ais.marketbackend.ventas.api.dtos.requests;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import java.math.BigDecimal;

public record LineaVentaRequest(
        @NotNull(message = "El producto es obligatorio") Long productoId,

        @NotNull(message = "La cantidad es obligatoria")
        @Positive(message = "La cantidad debe ser mayor que cero")
        @Digits(integer = 12, fraction = 0, message = "La cantidad debe ser un número entero")
        BigDecimal cantidad,

        // Opcional e ignorado: el servidor usa siempre el precio vigente de la tienda
        // (VentaServiceImpl.conPrecioVigente). Se acepta para no romper clientes viejos.
        @DecimalMin(value = "0", message = "El precio unitario no puede ser negativo")
        @Digits(integer = 10, fraction = 2, message = "El precio unitario no puede tener más de 2 decimales")
        BigDecimal precioUnitario) {
}
