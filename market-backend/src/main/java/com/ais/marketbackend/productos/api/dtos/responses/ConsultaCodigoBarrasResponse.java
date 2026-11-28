package com.ais.marketbackend.productos.api.dtos.responses;

import java.util.List;

/**
 * Ver {@code ConsultaCodigoBarras}. {@code existente}, {@code configuracionTienda} y
 * {@code sugerencia} pueden venir en {@code null}; {@code preciosGrupo} nunca (lista vacía).
 * {@code margenSugerido} como texto, p. ej. "0.30".
 */
public record ConsultaCodigoBarrasResponse(
        ProductoResponse existente, ProductoTiendaResponse configuracionTienda, SugerenciaProductoResponse sugerencia,
        List<PrecioTiendaGrupoResponse> preciosGrupo, String margenSugerido) {
}
