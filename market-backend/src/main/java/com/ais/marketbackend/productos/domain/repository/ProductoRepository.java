package com.ais.marketbackend.productos.domain.repository;

import com.ais.marketbackend.productos.domain.model.Producto;
import com.ais.marketbackend.shared.domain.Pagina;
import java.util.List;
import java.util.Optional;

public interface ProductoRepository {

    Producto save(Producto producto);

    Optional<Producto> findById(Long id);

    /** Igual que {@link #findById}, con bloqueo pesimista de escritura: serializa cambios a la galería del producto. */
    Optional<Producto> findByIdConBloqueo(Long id);

    boolean existsByCodigoInterno(String codigoInterno);

    boolean existsByCodigoBarras(String codigoBarras);

    Optional<Producto> findByCodigoBarras(String codigoBarras);

    Optional<String> findMaxCodigoBarrasInterno();

    /** Sin paginar — uso interno. El endpoint público usa la variante paginada. */
    List<Producto> findAll();

    Pagina<Producto> findAll(int pagina, int tamano);
}
