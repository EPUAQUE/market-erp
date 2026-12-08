package com.ais.marketbackend.productos.infrastructure.persistence.repositories;

import com.ais.marketbackend.productos.infrastructure.persistence.entities.ProductoEntity;
import jakarta.persistence.LockModeType;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface ProductoJpaRepository extends JpaRepository<ProductoEntity, Long> {

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select p from ProductoEntity p where p.id = :id")
    Optional<ProductoEntity> findByIdConBloqueo(@Param("id") Long id);

    boolean existsByCodigoInterno(String codigoInterno);

    boolean existsByCodigoBarras(String codigoBarras);

    Optional<ProductoEntity> findByCodigoBarras(String codigoBarras);

    /** Mayor código interno GS1 (EAN-13 "20…") — ver {@code CodigoBarrasInterno}. Mismo largo → max de texto = max numérico. */
    @Query(value = "SELECT MAX(codigo_barras) FROM producto WHERE codigo_barras ~ '^20[0-9]{11}$'", nativeQuery = true)
    Optional<String> findMaxCodigoBarrasInterno();
}
