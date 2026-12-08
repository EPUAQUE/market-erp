package com.ais.marketbackend.unidadesmedida.application.dtos;

import com.ais.marketbackend.unidadesmedida.domain.model.EstadoUnidadMedida;

public record UnidadMedidaResumen(
        Long id, String nombre, String abreviacion, EstadoUnidadMedida estado, boolean permiteFraccion) {

    /** Unidad entera (sin fracción), el caso de casi todo el catálogo. */
    public UnidadMedidaResumen(Long id, String nombre, String abreviacion, EstadoUnidadMedida estado) {
        this(id, nombre, abreviacion, estado, false);
    }
}
