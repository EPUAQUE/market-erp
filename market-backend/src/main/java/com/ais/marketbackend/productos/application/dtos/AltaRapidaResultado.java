package com.ais.marketbackend.productos.application.dtos;

/** @param configuracionTienda {@code null} si el alta no incluyó precio de venta. */
public record AltaRapidaResultado(ProductoResumen producto, ProductoTiendaResumen configuracionTienda) {
}
