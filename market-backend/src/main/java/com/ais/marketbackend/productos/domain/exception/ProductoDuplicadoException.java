package com.ais.marketbackend.productos.domain.exception;

import com.ais.marketbackend.shared.exceptions.BusinessException;
import org.springframework.http.HttpStatus;

public class ProductoDuplicadoException extends BusinessException {

    public ProductoDuplicadoException(String codigoInterno) {
        super("Ya existe un producto con el código interno '" + codigoInterno + "'.");
    }

    private ProductoDuplicadoException(String mensaje, boolean mensajeCompleto) {
        super(mensaje);
    }

    public static ProductoDuplicadoException porCodigoBarras(String codigoBarras) {
        return new ProductoDuplicadoException(
                "Ya existe un producto con el código de barras '" + codigoBarras + "'.", true);
    }

    @Override
    public HttpStatus httpStatus() {
        return HttpStatus.CONFLICT;
    }

    @Override
    public String errorCode() {
        return "PRODUCTO_DUPLICADO";
    }
}
