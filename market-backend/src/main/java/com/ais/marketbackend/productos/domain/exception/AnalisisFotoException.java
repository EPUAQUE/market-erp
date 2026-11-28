package com.ais.marketbackend.productos.domain.exception;

import com.ais.marketbackend.shared.exceptions.BusinessException;
import org.springframework.http.HttpStatus;

/** La IA de fotos no está configurada (503) o no pudo identificar el producto (502). */
public class AnalisisFotoException extends BusinessException {

    private final HttpStatus status;
    private final String codigo;

    private AnalisisFotoException(String mensaje, HttpStatus status, String codigo) {
        super(mensaje);
        this.status = status;
        this.codigo = codigo;
    }

    public static AnalisisFotoException noDisponible() {
        return new AnalisisFotoException(
                "El análisis de fotos con IA no está configurado en el servidor.",
                HttpStatus.SERVICE_UNAVAILABLE, "ANALISIS_FOTO_NO_DISPONIBLE");
    }

    public static AnalisisFotoException sinResultado() {
        return new AnalisisFotoException(
                "No se pudo identificar el producto en la foto. Intenta con otra foto o llena los datos a mano.",
                HttpStatus.BAD_GATEWAY, "ANALISIS_FOTO_SIN_RESULTADO");
    }

    public static AnalisisFotoException imagenInvalida(String detalle) {
        return new AnalisisFotoException(detalle, HttpStatus.BAD_REQUEST, "ANALISIS_FOTO_IMAGEN_INVALIDA");
    }

    @Override
    public HttpStatus httpStatus() {
        return status;
    }

    @Override
    public String errorCode() {
        return codigo;
    }
}
