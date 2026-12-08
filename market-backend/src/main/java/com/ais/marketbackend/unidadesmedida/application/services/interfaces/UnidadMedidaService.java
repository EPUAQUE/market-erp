package com.ais.marketbackend.unidadesmedida.application.services.interfaces;

import com.ais.marketbackend.unidadesmedida.application.dtos.UnidadMedidaResumen;
import java.util.List;

public interface UnidadMedidaService {

    /** Crea una unidad entera (sin fracción). */
    default UnidadMedidaResumen crear(String nombre, String abreviacion) {
        return crear(nombre, abreviacion, false);
    }

    UnidadMedidaResumen crear(String nombre, String abreviacion, boolean permiteFraccion);

    /** Actualiza nombre y abreviación conservando si la unidad permite fracción. */
    default UnidadMedidaResumen actualizar(Long id, String nombre, String abreviacion) {
        return actualizar(id, nombre, abreviacion, null);
    }

    /** {@code permiteFraccion} en {@code null} conserva el valor actual. */
    UnidadMedidaResumen actualizar(Long id, String nombre, String abreviacion, Boolean permiteFraccion);

    UnidadMedidaResumen obtener(Long id);

    void activar(Long id);

    void desactivar(Long id);

    List<UnidadMedidaResumen> listar();
}
