package com.ais.marketbackend.productos.application.services.interfaces;

import com.ais.marketbackend.productos.application.dtos.AnalisisFotoProducto;

/** Identificación de productos por foto con IA, para el alta rápida. */
public interface ProductoAnalisisFotoService {

    /** Hay IA de fotos configurada (API key presente en el servidor). */
    boolean disponible();

    /**
     * Identifica el producto de la foto y lo resuelve contra las categorías,
     * marcas y unidades ACTIVAS propias. Lanza {@code AnalisisFotoException}
     * si no está configurada, la imagen no es válida o no hubo resultado.
     */
    AnalisisFotoProducto analizar(byte[] imagen, String mediaType);
}
