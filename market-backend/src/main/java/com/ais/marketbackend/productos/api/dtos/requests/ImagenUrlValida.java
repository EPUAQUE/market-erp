package com.ais.marketbackend.productos.api.dtos.requests;

/**
 * Valores aceptados en {@code imagenUrl} al crear o editar un producto: vacío, una
 * imagen propia ya subida ({@code /api/v1/productos/imagenes/<archivo>}) o una URL
 * http(s) externa (p. ej. Open Food Facts en el alta rápida). Antes se aceptaba
 * cualquier texto, incluidos esquemas como {@code javascript:} o {@code data:} que
 * los clientes luego ponen en un {@code <img src>}.
 */
public final class ImagenUrlValida {

    public static final String PATRON =
            "^$|^/api/v1/productos/imagenes/[A-Za-z0-9._-]+$|^https?://[^\s\"'<>]+$";

    public static final String MENSAJE =
            "La imagen debe ser una foto subida al sistema o una URL http(s).";

    private ImagenUrlValida() {
    }
}
