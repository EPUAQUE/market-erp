package com.ais.marketbackend.productos.application.dtos;

import java.math.BigDecimal;

/** Precio de venta vigente de un producto en otra tienda del mismo grupo — base del precio sugerido. */
public record PrecioTiendaGrupo(Long tiendaId, String tiendaNombre, BigDecimal precioVenta) {
}
