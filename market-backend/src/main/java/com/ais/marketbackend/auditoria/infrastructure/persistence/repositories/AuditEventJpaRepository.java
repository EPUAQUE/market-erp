package com.ais.marketbackend.auditoria.infrastructure.persistence.repositories;

import com.ais.marketbackend.auditoria.infrastructure.persistence.entities.AuditEventEntity;
import java.util.Collection;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AuditEventJpaRepository extends JpaRepository<AuditEventEntity, Long> {

    Page<AuditEventEntity> findByTiendaId(Long tiendaId, Pageable pageable);

    Page<AuditEventEntity> findByTiendaIdIn(Collection<Long> tiendaIds, Pageable pageable);

    Page<AuditEventEntity> findByTiendaIdInAndAccion(Collection<Long> tiendaIds, String accion, Pageable pageable);

    Page<AuditEventEntity> findByAccion(String accion, Pageable pageable);

    Page<AuditEventEntity> findByTiendaIdAndAccion(Long tiendaId, String accion, Pageable pageable);

    boolean existsByAccionAndTiendaIdAndCorrelationId(String accion, Long tiendaId, String correlationId);
}
