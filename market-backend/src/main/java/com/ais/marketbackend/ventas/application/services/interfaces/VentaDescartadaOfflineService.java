package com.ais.marketbackend.ventas.application.services.interfaces;

import com.ais.marketbackend.auditoria.application.dtos.AuditEventResumen;
import com.ais.marketbackend.shared.domain.Pagina;
import com.ais.marketbackend.ventas.application.dtos.DescarteVentaOffline;

public interface VentaDescartadaOfflineService {

    /**
     * Deja rastro en la auditoría de una venta offline que la app descartó sin
     * sincronizar. Idempotente por {@code correlationId}: la app reintenta el envío
     * hasta recibir respuesta, y un reintento no duplica la fila.
     */
    void registrar(Long tiendaId, Long actorId, String actorUsername, DescarteVentaOffline descarte);

    /** Más reciente primero. */
    Pagina<AuditEventResumen> listar(Long tiendaId, int pagina, int tamano);
}
