package com.ais.marketbackend.productos.domain.exception;

import com.ais.marketbackend.shared.exceptions.BusinessException;
import org.springframework.http.HttpStatus;

/** Cantidad con decimales para un producto cuya unidad de medida no permite fracción. */
public class CantidadFraccionariaNoPermitidaException extends BusinessException {

    public CantidadFraccionariaNoPermitidaException(String producto, String unidad) {
        super("El producto \"" + producto + "\" se vende por unidades enteras (unidad: " + unidad
                + "). Solo los productos con una unidad que permite fracción, como Libra, aceptan decimales.");
    }

    @Override
    public HttpStatus httpStatus() {
        return HttpStatus.BAD_REQUEST;
    }

    @Override
    public String errorCode() {
        return "CANTIDAD_FRACCIONARIA_NO_PERMITIDA";
    }
}
