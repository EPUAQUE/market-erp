package com.ais.marketbackend.productos.api.dtos.responses;

/** Ver {@code ConsultaCodigoBarras} — los tres campos pueden venir en {@code null}. */
public record ConsultaCodigoBarrasResponse(
        ProductoResponse existente, ProductoTiendaResponse configuracionTienda, SugerenciaProductoResponse sugerencia) {
}
