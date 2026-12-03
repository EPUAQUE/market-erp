package com.ais.marketbackend.productos.domain.repository;

import com.ais.marketbackend.productos.domain.model.ProductoImagen;
import java.util.List;
import java.util.Optional;

public interface ProductoImagenRepository {

    ProductoImagen save(ProductoImagen imagen);

    Optional<ProductoImagen> findById(Long id);

    /** Adicionales del producto, ordenadas por {@code orden} y luego id. */
    List<ProductoImagen> findByProductoId(Long productoId);

    void deleteById(Long id);
}
