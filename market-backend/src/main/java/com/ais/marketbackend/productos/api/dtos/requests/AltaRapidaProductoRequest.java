package com.ais.marketbackend.productos.api.dtos.requests;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;

/**
 * Alta rápida desde la app (escaneo). {@code precioVenta} es opcional: sin él
 * el producto se crea pero no queda asignado a la tienda (no aparece en el POS).
 */
public record AltaRapidaProductoRequest(
        @NotBlank(message = "El código interno es obligatorio")
        @Size(max = 40, message = "El código interno no puede superar 40 caracteres")
        String codigoInterno,

        @Size(max = 40, message = "El código de barras no puede superar 40 caracteres")
        String codigoBarras,

        @NotBlank(message = "El nombre es obligatorio")
        @Size(max = 150, message = "El nombre no puede superar 150 caracteres")
        String nombre,

        @Size(max = 100, message = "La descripción corta no puede superar 100 caracteres")
        String descripcionCorta,

        @NotNull(message = "La categoría es obligatoria") Long categoriaId,
        @NotNull(message = "La marca es obligatoria") Long marcaId,
        @NotNull(message = "La unidad de medida es obligatoria") Long unidadMedidaId,

        @Size(max = 500, message = "La imagen no puede superar 500 caracteres")
        @Pattern(regexp = ImagenUrlValida.PATRON, message = ImagenUrlValida.MENSAJE)
        String imagenUrl,

        @NotNull(message = "La tienda es obligatoria") Long tiendaId,

        @DecimalMin(value = "0", message = "El precio de venta no puede ser negativo")
        BigDecimal precioVenta) {
}
