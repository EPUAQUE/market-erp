package com.ais.marketbackend.ventas.domain.exception;

import com.ais.marketbackend.shared.exceptions.BusinessException;
import org.springframework.http.HttpStatus;

/**
 * Se lanza al completar una venta con pago en EFECTIVO (total o parte de un
 * MIXTO) si la tienda no tiene una caja abierta. Tarjeta/transferencia/crédito
 * no la exigen: no pasan por la gaveta (decisión 2026-12-07, arqueo solo de
 * efectivo) —
 * sin esto, {@code CajaService.registrarMovimientoSiHayAbierta} descartaba el
 * ingreso en silencio (diseñado así a propósito para Cuentas por
 * Cobrar/Pagar, donde una tienda puede no operar caja diaria) y la venta se
 * completaba sin ningún registro de cuánto efectivo debería haber en caja.
 */
public class CajaNoAbiertaException extends BusinessException {

    public CajaNoAbiertaException(Long tiendaId) {
        super("No hay una caja abierta para la tienda " + tiendaId
                + ". Debe abrir turno antes de completar esta venta.");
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
