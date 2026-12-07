package com.ais.marketbackend.caja.domain.exception;

import com.ais.marketbackend.shared.exceptions.BusinessException;
import org.springframework.http.HttpStatus;

/**
 * Entra efectivo (venta o cobro) y la tienda no tiene una caja abierta: ese dinero
 * no quedaría en ningún turno y el arqueo no cuadraría. Mismo código que
 * {@code ventas.domain.exception.CajaNoAbiertaException}, para que los clientes
 * muestren el mismo mensaje ("abre la caja primero").
 */
public class CajaNoAbiertaParaEfectivoException extends BusinessException {

    public CajaNoAbiertaParaEfectivoException(Long tiendaId) {
        super("No hay una caja abierta para la tienda " + tiendaId
                + ". Abra la caja antes de recibir efectivo.");
    }

    @Override
    public HttpStatus httpStatus() {
        return HttpStatus.CONFLICT;
    }

    @Override
    public String errorCode() {
        return "CAJA_NO_ABIERTA";
    }
}
