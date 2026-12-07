package com.ais.marketbackend.auditoria.domain.repository;

import com.ais.marketbackend.auditoria.domain.model.AuditEvent;
import com.ais.marketbackend.shared.domain.Pagina;
import java.util.Set;

public interface AuditEventRepository {

    AuditEvent save(AuditEvent evento);

    /** Orden más reciente primero — no todo evento tiene tienda (ej. login fallido). */
    Pagina<AuditEvent> listarTodo(int pagina, int tamano);

    Pagina<AuditEvent> listarPorTienda(Long tiendaId, int pagina, int tamano);

    /** Eventos de cualquiera de esas tiendas (excluye los que no tienen tienda). */
    Pagina<AuditEvent> listarPorTiendas(Set<Long> tiendaIds, int pagina, int tamano);
}
