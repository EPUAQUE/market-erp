package com.ais.marketbackend.productos.application.services.interfaces;

import com.ais.marketbackend.productos.application.dtos.ImagenProducto;
import java.util.List;

/**
 * Galería de fotos de un producto: la principal ({@code producto.imagen_url},
 * la que usan el POS y el catálogo offline) más hasta
 * {@code MAX_IMAGENES - 1} adicionales. Todas las operaciones devuelven la
 * galería completa resultante, principal primero.
 */
public interface ProductoImagenService {

    /** Total por producto, principal incluida. */
    int MAX_IMAGENES = 6;

    List<ImagenProducto> listar(Long productoId);

    /**
     * Sin principal, la nueva pasa a ser la principal; si no, se agrega al
     * final. Lanza {@code ImagenInvalidaException} si ya hay {@link #MAX_IMAGENES}.
     */
    List<ImagenProducto> agregar(Long productoId, String url);

    /** Falla con {@code ImagenInvalidaException} si ya no cabe otra foto (antes de guardar el archivo). */
    void validarCupo(Long productoId);

    /** Quita una adicional. {@code urlEliminada} = archivo que ya nadie usa. */
    Resultado eliminar(Long productoId, Long imagenId);

    /** Quita la principal; la primera adicional (si hay) pasa a ser la principal. */
    Resultado eliminarPrincipal(Long productoId);

    /** Intercambia: la adicional pasa a principal y la principal ocupa su lugar. */
    List<ImagenProducto> hacerPrincipal(Long productoId, Long imagenId);

    record Resultado(List<ImagenProducto> imagenes, String urlEliminada) {
    }
}
