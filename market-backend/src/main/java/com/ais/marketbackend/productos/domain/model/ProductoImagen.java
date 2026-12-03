package com.ais.marketbackend.productos.domain.model;

/**
 * Imagen ADICIONAL de un producto (la principal vive en
 * {@link Producto#getImagenUrl()}). {@code orden} ascendente = orden en la
 * galería, después de la principal.
 */
public record ProductoImagen(Long id, Long productoId, String url, int orden) {

    public ProductoImagen conUrl(String nuevaUrl) {
        return new ProductoImagen(id, productoId, nuevaUrl, orden);
    }
}
