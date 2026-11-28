package com.ais.marketbackend.productos.api.dtos.responses;

public record SugerenciaProductoResponse(
        String nombre, String marca, String cantidad, String imagenUrl, String fuente) {
}
