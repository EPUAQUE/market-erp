package com.ais.marketbackend.compras.api.dtos.requests;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

public record CrearCompraRequest(
        @NotNull(message = "El proveedor es obligatorio") Long proveedorId,

        @NotEmpty(message = "La compra debe tener al menos una línea")
        List<@Valid LineaCompraRequest> lineas,

        // Opcional. Con ella, reenviar la misma compra no crea otra.
        @Size(max = 100, message = "El correlationId no puede exceder 100 caracteres")
        String correlationId) {
}
