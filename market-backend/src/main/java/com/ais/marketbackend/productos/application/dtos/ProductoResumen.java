package com.ais.marketbackend.productos.application.dtos;

/**
 * {@code unidadAbreviacion}/{@code permiteFraccion} vienen de la unidad de medida
 * del producto. Van aquí, y no solo en {@code /unidades-medida}, porque ese
 * endpoint exige {@code UNIDADES_MEDIDA_VER} y cajeros y encargados no lo tienen:
 * el POS y los formularios necesitan saber si el producto se vende por peso.
 */
public record ProductoResumen(
        Long id, String codigoInterno, String codigoBarras, String nombre, String descripcion,
        String descripcionCorta, Long categoriaId, Long marcaId, Long unidadMedidaId, String imagenUrl,
        boolean activo, String unidadAbreviacion, boolean permiteFraccion) {

    /** Sin datos de unidad (producto por unidad entera). */
    public ProductoResumen(
            Long id, String codigoInterno, String codigoBarras, String nombre, String descripcion,
            String descripcionCorta, Long categoriaId, Long marcaId, Long unidadMedidaId, String imagenUrl,
            boolean activo) {
        this(id, codigoInterno, codigoBarras, nombre, descripcion, descripcionCorta, categoriaId, marcaId,
                unidadMedidaId, imagenUrl, activo, null, false);
    }
}
