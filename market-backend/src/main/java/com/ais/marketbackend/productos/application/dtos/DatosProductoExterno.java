package com.ais.marketbackend.productos.application.dtos;

/**
 * Datos sugeridos por un catálogo público de códigos de barras (hoy Open Food
 * Facts) para precargar el formulario de alta rápida. Todos los campos son
 * opcionales — el catálogo externo suele traer solo nombre y marca, y nunca
 * categoría/unidad del catálogo propio.
 *
 * @param cantidad presentación tal como la reporta el catálogo, p. ej. "600 ml".
 */
public record DatosProductoExterno(String nombre, String marca, String cantidad, String imagenUrl, String fuente) {
}
