package com.ais.marketbackend.productos.application.dtos;

/**
 * Resultado de consultar un código de barras en el alta rápida.
 *
 * @param existente producto del catálogo propio con ese código, o {@code null}.
 * @param configuracionTienda configuración (precio) del producto existente en la
 *        tienda consultada, o {@code null} si no existe o no está asignado a ella.
 * @param sugerencia datos del catálogo externo — solo se consulta cuando no hay
 *        producto existente; {@code null} si no aparece o el servicio no responde.
 */
public record ConsultaCodigoBarras(
        ProductoResumen existente, ProductoTiendaResumen configuracionTienda, DatosProductoExterno sugerencia) {
}
