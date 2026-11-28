package com.ais.marketbackend.productos.application.dtos;

/**
 * Sugerencia de la IA ya resuelta contra el catálogo propio: ids de
 * categoría/marca/unidad cuando hay coincidencia; {@code marca} trae el texto
 * leído aunque no exista (para ofrecer crearla).
 */
public record AnalisisFotoProducto(
        String nombre, String marca, Long marcaId, String presentacion, Long categoriaId, Long unidadMedidaId,
        String fuente) {
}
