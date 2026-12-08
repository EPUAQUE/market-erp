package com.ais.marketbackend.productos.api.dtos.responses;

import lombok.Builder;
import lombok.Value;

@Value
@Builder
public class ProductoResponse {

    Long id;
    String codigoInterno;
    String codigoBarras;
    String nombre;
    String descripcion;
    String descripcionCorta;
    Long categoriaId;
    Long marcaId;
    Long unidadMedidaId;
    String imagenUrl;
    boolean activo;
    /** Abreviación de la unidad de medida (p. ej. "lb"); null si la unidad no existe. */
    String unidadAbreviacion;
    /** Si el producto se vende por peso y admite cantidades con decimales. */
    boolean permiteFraccion;
}
