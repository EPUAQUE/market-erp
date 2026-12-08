package com.ais.marketbackend.compras.infrastructure.persistence.adapters;

import com.ais.marketbackend.compras.domain.exception.ReferenciaInvalidaException;
import com.ais.marketbackend.compras.domain.model.Compra;
import com.ais.marketbackend.compras.domain.repository.CompraRepository;
import com.ais.marketbackend.compras.infrastructure.persistence.mappers.CompraEntityMapper;
import com.ais.marketbackend.compras.infrastructure.persistence.repositories.CompraJpaRepository;
import com.ais.marketbackend.shared.domain.Pagina;
import com.ais.marketbackend.shared.infrastructure.persistence.PaginaMapper;
import java.util.List;
import java.util.Optional;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Component;

@Component
public class CompraRepositoryAdapter implements CompraRepository {

    private static final Sort MAS_RECIENTE_PRIMERO = Sort.by(Sort.Direction.DESC, "fecha");

    private final CompraJpaRepository jpaRepository;
    private final CompraEntityMapper mapper;

    public CompraRepositoryAdapter(CompraJpaRepository jpaRepository, CompraEntityMapper mapper) {
        this.jpaRepository = jpaRepository;
        this.mapper = mapper;
    }

    @Override
    public Compra save(Compra compra) {
        try {
            return mapper.toDomain(jpaRepository.save(mapper.toEntity(compra)));
        } catch (DataIntegrityViolationException e) {
            throw new ReferenciaInvalidaException("El proveedor, la tienda o el producto indicado no existe.");
        }
    }

    @Override
    public Optional<Compra> findById(Long id) {
        return jpaRepository.findById(id).map(mapper::toDomain);
    }

    @Override
    public Optional<Compra> findByTiendaIdAndCorrelationId(Long tiendaId, String correlationId) {
        return jpaRepository.findByTiendaIdAndCorrelationId(tiendaId, correlationId).map(mapper::toDomain);
    }

    @Override
    public Optional<Compra> findByIdConBloqueo(Long id) {
        return jpaRepository.findByIdConBloqueo(id).map(mapper::toDomain);
    }

    @Override
    public List<Compra> findByTiendaId(Long tiendaId) {
        return jpaRepository.findByTiendaId(tiendaId).stream().map(mapper::toDomain).toList();
    }

    @Override
    public Pagina<Compra> findByTiendaId(Long tiendaId, int pagina, int tamano) {
        return PaginaMapper.desde(jpaRepository
                .findByTiendaId(tiendaId, PageRequest.of(pagina, tamano, MAS_RECIENTE_PRIMERO))
                .map(mapper::toDomain));
    }
}
