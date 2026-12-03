package com.ais.marketbackend.productos.api.dtos.responses;

/**
 * Sugerencia de la IA por foto; cualquier campo puede venir en null.
 * {@code categoriaNueva}: nombre propuesto cuando ninguna categoría propia
 * encaja (solo si {@code categoriaId} es null).
 */
public record AnalisisFotoResponse(
        String nombre, String marca, Long marcaId, String presentacion, Long categoriaId, String categoriaNueva,
        Long unidadMedidaId, String fuente) {
}
