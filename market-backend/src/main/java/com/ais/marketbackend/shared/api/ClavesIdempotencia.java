package com.ais.marketbackend.shared.api;

/** Normaliza el {@code correlationId} que manda el cliente como clave de idempotencia. */
public final class ClavesIdempotencia {

    private ClavesIdempotencia() {
    }

    /** {@code null} o en blanco = sin clave (sin idempotencia); si no, recortada. */
    public static String normalizar(String correlationId) {
        if (correlationId == null) {
            return null;
        }
        String recortada = correlationId.trim();
        return recortada.isEmpty() ? null : recortada;
    }
}
