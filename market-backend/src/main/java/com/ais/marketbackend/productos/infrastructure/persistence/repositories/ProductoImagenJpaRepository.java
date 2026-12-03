package com.ais.marketbackend.productos.infrastructure.persistence.repositories;

import com.ais.marketbackend.productos.infrastructure.persistence.entities.ProductoImagenEntity;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ProductoImagenJpaRepository extends JpaRepository<ProductoImagenEntity, Long> {

    List<ProductoImagenEntity> findByProductoIdOrderByOrdenAscIdAsc(Long productoId);
}
