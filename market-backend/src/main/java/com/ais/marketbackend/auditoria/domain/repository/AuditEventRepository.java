package com.ais.marketbackend.auditoria.domain.repository;

import com.ais.marketbackend.auditoria.domain.model.AuditEvent;
import com.ais.marketbackend.shared.domain.Pagina;
import java.util.Set;

public interface AuditEventRepository {

    AuditEvent save(AuditEvent evento);

    /** Orden más reciente primero — no todo evento tiene tienda (ej. login fallido). */
    /** {@code accion} opcional: {@code null} = todas las acciones. */
    Pagina<AuditEvent> listarTodo(String accion, int pagina, int tamano);

    Pagina<AuditEvent> listarPorTienda(Long tiendaId, String accion, int pagina, int tamano);

    /** Eventos de cualquiera de esas tiendas (excluye los que no tienen tienda). */
    Pagina<AuditEvent> listarPorTiendas(Set<Long> tiendaIds, String accion, int pagina, int tamano);

    boolean existe(String accion, Long tiendaId, String correlationId);
}
