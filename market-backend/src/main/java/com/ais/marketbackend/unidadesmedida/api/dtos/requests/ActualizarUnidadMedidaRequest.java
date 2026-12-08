package com.ais.marketbackend.unidadesmedida.api.dtos.requests;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ActualizarUnidadMedidaRequest(
        @NotBlank(message = "El nombre es obligatorio")
        @Size(max = 60, message = "El nombre no puede superar 60 caracteres")
        String nombre,

        @NotBlank(message = "La abreviación es obligatoria")
        @Size(max = 10, message = "La abreviación no puede superar 10 caracteres")
        String abreviacion,

        /**
         * Opcional: {@code null} conserva el valor actual, para que un cliente
         * que todavía no conoce el campo no apague la fracción de "Libra" al editar.
         */
        Boolean permiteFraccion) {
}
