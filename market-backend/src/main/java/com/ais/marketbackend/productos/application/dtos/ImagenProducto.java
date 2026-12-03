package com.ais.marketbackend.productos.application.dtos;

/**
 * Una foto de la galería del producto. La principal ({@code producto.imagen_url})
 * va primero, con {@code principal = true} e {@code id = null} (no vive en
 * {@code producto_imagen}); las adicionales llevan su id.
 */
public record ImagenProducto(Long id, String url, boolean principal) {
}
