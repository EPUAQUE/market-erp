package com.ais.marketbackend.shared.exceptions;

import org.springframework.http.HttpStatus;

/**
 * Un {@code correlationId} ya usado llegó de nuevo con un contenido distinto (otro
 * monto, otro método, otras líneas): no es un reintento legítimo sino una clave
 * reutilizada para otro comando. Un reintento con el mismo contenido nunca llega
 * aquí — devuelve el resultado original sin volver a aplicarlo. Mismo código que
 * {@code ventas.domain.exception.CorrelationIdReutilizadoException}.
 */
public class ClaveIdempotenciaReutilizadaException extends BusinessException {

    public ClaveIdempotenciaReutilizadaException(String correlationId, String operacion) {
        super("El correlationId '" + correlationId + "' ya se usó para " + operacion + " distinto.");
    }

    @Override
    public HttpStatus httpStatus() {
        return HttpStatus.CONFLICT;
    }

    @Override
    public String errorCode() {
        return "CORRELATION_ID_REUTILIZADO";
    }
}
