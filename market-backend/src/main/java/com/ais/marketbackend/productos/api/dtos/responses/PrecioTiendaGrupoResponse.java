package com.ais.marketbackend.productos.api.dtos.responses;

/** {@code precioVenta} como texto (toPlainString) — misma convención que el resto de montos de la API. */
public record PrecioTiendaGrupoResponse(Long tiendaId, String tiendaNombre, String precioVenta) {
}
