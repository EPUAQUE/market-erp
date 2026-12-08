package com.ais.marketbackend.shared.api;

import java.math.BigDecimal;

/**
 * Formato de cantidades (no montos) en las respuestas de la API. Las columnas de
 * cantidad tienen escala 4 por la venta por peso, así que Postgres devuelve
 * {@code 2.0000} para 2 unidades: se quitan los ceros sobrantes para que la API
 * siga respondiendo {@code "2"} a las cantidades enteras y {@code "0.25"} a un
 * cuarto de libra, sin notación científica ({@code 100} y no {@code 1E+2}).
 */
public final class Cantidades {

    private Cantidades() {
    }

    public static String formatear(BigDecimal cantidad) {
        if (cantidad == null) {
            return null;
        }
        if (cantidad.signum() == 0) {
            return "0";
        }
        return cantidad.stripTrailingZeros().toPlainString();
    }
}
