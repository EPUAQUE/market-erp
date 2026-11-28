package com.ais.marketbackend.productos.application.dtos;

import java.math.BigDecimal;
import java.util.List;

/**
 * Resultado de consultar un código de barras en el alta rápida.
 *
 * @param existente producto del catálogo propio con ese código, o {@code null}.
 * @param configuracionTienda configuración (precio) del producto existente en la
 *        tienda consultada, o {@code null} si no existe o no está asignado a ella.
 * @param sugerencia datos del catálogo externo — solo se consulta cuando no hay
 *        producto existente; {@code null} si no aparece o el servicio no responde.
 * @param preciosGrupo precio del producto existente en las OTRAS tiendas del grupo
 *        (solo cuando aún no está asignado a esta tienda); vacío si no aplica.
 * @param margenSugerido margen sobre costo para sugerir precio (0.30 = 30 %); el
 *        cliente lo aplica al último costo de compra o al costo que escriba.
 */
public record ConsultaCodigoBarras(
        ProductoResumen existente, ProductoTiendaResumen configuracionTienda, DatosProductoExterno sugerencia,
        List<PrecioTiendaGrupo> preciosGrupo, BigDecimal margenSugerido) {
}
