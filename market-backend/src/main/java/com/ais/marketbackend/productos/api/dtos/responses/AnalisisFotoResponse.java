package com.ais.marketbackend.productos.api.dtos.responses;

/** Sugerencia de la IA por foto; cualquier campo puede venir en null. */
public record AnalisisFotoResponse(
        String nombre, String marca, Long marcaId, String presentacion, Long categoriaId, Long unidadMedidaId,
        String fuente) {
}
