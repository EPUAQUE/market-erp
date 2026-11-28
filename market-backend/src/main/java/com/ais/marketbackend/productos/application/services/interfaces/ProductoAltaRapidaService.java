package com.ais.marketbackend.productos.application.services.interfaces;

import com.ais.marketbackend.productos.application.dtos.AltaRapidaResultado;
import com.ais.marketbackend.productos.application.dtos.ConsultaCodigoBarras;
import java.math.BigDecimal;

/**
 * Alta rápida de productos por escaneo (app Flutter): consultar un código de
 * barras contra el catálogo propio + catálogo externo, y crear el producto con
 * su precio en la tienda en una sola transacción.
 */
public interface ProductoAltaRapidaService {

    ConsultaCodigoBarras consultar(String codigoBarras, Long tiendaId);

    /** Para productos sin código de barras (frutas, pan, artículos sueltos). */
    String siguienteCodigoInterno();

    /**
     * Crea el producto y, si {@code precioVenta} no es {@code null}, lo asigna a
     * {@code tiendaId} con ese precio (stock mínimo/máximo en 0, venta e ingreso
     * permitidos). Todo o nada: si la asignación falla, el producto no queda creado.
     */
    AltaRapidaResultado crear(
            String codigoInterno, String codigoBarras, String nombre, String descripcionCorta, Long categoriaId,
            Long marcaId, Long unidadMedidaId, String imagenUrl, Long tiendaId, BigDecimal precioVenta);
}
