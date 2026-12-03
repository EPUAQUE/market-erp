package com.ais.marketbackend.productos.infrastructure.persistence.adapters;

import com.ais.marketbackend.productos.domain.model.ProductoImagen;
import com.ais.marketbackend.productos.domain.repository.ProductoImagenRepository;
import com.ais.marketbackend.productos.infrastructure.persistence.entities.ProductoImagenEntity;
import com.ais.marketbackend.productos.infrastructure.persistence.repositories.ProductoImagenJpaRepository;
import java.util.List;
import java.util.Optional;
import org.springframework.stereotype.Component;

@Component
public class ProductoImagenRepositoryAdapter implements ProductoImagenRepository {

    private final ProductoImagenJpaRepository jpaRepository;

    public ProductoImagenRepositoryAdapter(ProductoImagenJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public ProductoImagen save(ProductoImagen imagen) {
        ProductoImagenEntity guardada = jpaRepository.save(
                new ProductoImagenEntity(imagen.id(), imagen.productoId(), imagen.url(), imagen.orden()));
        return toDomain(guardada);
    }

    @Override
    public Optional<ProductoImagen> findById(Long id) {
        return jpaRepository.findById(id).map(ProductoImagenRepositoryAdapter::toDomain);
    }

    @Override
    public List<ProductoImagen> findByProductoId(Long productoId) {
        return jpaRepository.findByProductoIdOrderByOrdenAscIdAsc(productoId).stream()
                .map(ProductoImagenRepositoryAdapter::toDomain)
                .toList();
    }

    @Override
    public void deleteById(Long id) {
        jpaRepository.deleteById(id);
    }

    private static ProductoImagen toDomain(ProductoImagenEntity e) {
        return new ProductoImagen(e.getId(), e.getProductoId(), e.getUrl(), e.getOrden());
    }
}
