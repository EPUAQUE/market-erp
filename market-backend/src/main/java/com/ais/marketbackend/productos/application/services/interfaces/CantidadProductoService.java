package com.ais.marketbackend.productos.application.services.interfaces;

import java.math.BigDecimal;

/**
 * Regla de venta por peso: un producto solo admite cantidades fraccionarias
 * (0.25 lb) si su unidad de medida lo permite ({@code permiteFraccion}); el
 * resto del catálogo sigue exigiendo cantidades enteras. La usan ventas,
 * compras, traslados y el ajuste manual de inventario antes de crear líneas.
 */
public interface CantidadProductoService {

    /**
     * Lanza {@code CantidadFraccionariaNoPermitidaException} si la cantidad tiene
     * decimales y la unidad del producto no los permite. Si el producto no existe
     * no hace nada: ese error lo reporta el flujo que crea la línea, como antes.
     */
    void validarCantidad(Long productoId, BigDecimal cantidad);
}
