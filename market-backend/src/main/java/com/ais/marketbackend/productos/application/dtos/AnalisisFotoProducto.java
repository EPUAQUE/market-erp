package com.ais.marketbackend.productos.application.dtos;

/**
 * Sugerencia de la IA ya resuelta contra el catálogo propio: ids de
 * categoría/marca/unidad cuando hay coincidencia; {@code marca} trae el texto
 * leído aunque no exista (para ofrecer crearla). {@code categoriaNueva} solo
 * viene cuando {@code categoriaId} es {@code null}: nombre general propuesto
 * por la IA porque ninguna categoría propia encaja — la app la crea al
 * guardar el producto.
 */
public record AnalisisFotoProducto(
        String nombre, String marca, Long marcaId, String presentacion, Long categoriaId, String categoriaNueva,
        Long unidadMedidaId, String fuente) {
}
