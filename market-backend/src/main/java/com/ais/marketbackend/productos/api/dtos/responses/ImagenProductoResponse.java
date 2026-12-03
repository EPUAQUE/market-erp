package com.ais.marketbackend.productos.api.dtos.responses;

/**
 * Foto de la galería del producto. La principal va primero con
 * {@code principal = true} e {@code id = null}; las adicionales traen su id
 * (para borrarlas o hacerlas principal).
 */
public record ImagenProductoResponse(Long id, String url, boolean principal) {
}
