package com.ais.marketbackend.productos.application.services.interfaces;

import java.util.List;
import java.util.Optional;

/**
 * Puerto hacia una IA con visión que identifica un producto a partir de la
 * foto de su empaque (hoy ChatGPT/OpenAI). Recibe las listas PROPIAS de
 * categorías y unidades para que elija entre ellas — nunca inventa una.
 */
public interface AnalizadorFotoProducto {

    /** {@code false} sin API key configurada: la función queda apagada. */
    boolean disponible();

    /**
     * {@link Optional#empty()} ante cualquier fallo (timeout, rechazo,
     * respuesta inválida) — es una ayuda, nunca debe bloquear el alta.
     */
    Optional<ProductoIdentificado> analizar(
            byte[] imagen, String mediaType, List<String> categorias, List<String> unidades);

    /**
     * Datos tal como los devolvió la IA. {@code categoria}/{@code unidad} son
     * uno de los nombres recibidos o {@code null} si ninguno aplica.
     * {@code categoriaNueva} es una categoría general propuesta por la IA
     * cuando ninguna de la lista aplica ({@code null} si sí eligió una).
     */
    record ProductoIdentificado(
            String nombre, String marca, String presentacion, String categoria, String categoriaNueva,
            String unidad) {
    }
}
