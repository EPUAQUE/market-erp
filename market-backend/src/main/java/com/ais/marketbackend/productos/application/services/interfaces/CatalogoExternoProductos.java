package com.ais.marketbackend.productos.application.services.interfaces;

import com.ais.marketbackend.productos.application.dtos.DatosProductoExterno;
import java.util.Optional;

/**
 * Puerto hacia un catálogo público de códigos de barras. Nunca lanza
 * excepción: si el servicio externo no responde, tarda o no conoce el código,
 * devuelve {@link Optional#empty()} — el alta rápida debe seguir funcionando
 * (formulario vacío) sin depender de un tercero.
 */
public interface CatalogoExternoProductos {

    Optional<DatosProductoExterno> buscar(String codigoBarras);
}
