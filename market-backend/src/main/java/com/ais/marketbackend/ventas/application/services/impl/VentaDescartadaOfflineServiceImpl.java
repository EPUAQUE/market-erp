package com.ais.marketbackend.ventas.application.services.impl;

import com.ais.marketbackend.auditoria.application.dtos.AuditEventResumen;
import com.ais.marketbackend.auditoria.application.services.interfaces.AuditoriaService;
import com.ais.marketbackend.auditoria.domain.model.AuditEvent;
import com.ais.marketbackend.auditoria.domain.model.ResultadoAuditoria;
import com.ais.marketbackend.auditoria.domain.service.AuditoriaRegistrador;
import com.ais.marketbackend.shared.domain.Pagina;
import com.ais.marketbackend.ventas.application.dtos.DescarteVentaOffline;
import com.ais.marketbackend.ventas.application.services.interfaces.VentaDescartadaOfflineService;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * La venta descartada nunca existió en el backend (no tiene id ni tocó inventario ni
 * caja): lo único que queda es esta fila de auditoría, visible para quien tenga
 * {@code VENTAS_DESCARTADAS_VER} (encargados incluidos) o {@code AUDITORIA_VER}. El
 * texto de {@code detalle} es lo que dice la app — el backend no puede verificarlo,
 * solo registra quién lo declaró y cuándo.
 */
@Service
@RequiredArgsConstructor
public class VentaDescartadaOfflineServiceImpl implements VentaDescartadaOfflineService {

    public static final String ACCION = "VENTA_OFFLINE_DESCARTADA";
    static final String ENTIDAD = "VENTA";

    private final AuditoriaRegistrador auditoriaRegistrador;
    private final AuditoriaService auditoriaService;

    @Override
    @Transactional
    public void registrar(Long tiendaId, Long actorId, String actorUsername, DescarteVentaOffline descarte) {
        if (auditoriaRegistrador.yaRegistrado(ACCION, tiendaId, descarte.correlationId())) {
            return;
        }
        auditoriaRegistrador.registrar(AuditEvent.nuevo(
                actorId, actorUsername, tiendaId, ACCION, ENTIDAD, null, ResultadoAuditoria.EXITO,
                descarte.correlationId(), detalle(descarte)));
    }

    @Override
    public Pagina<AuditEventResumen> listar(Long tiendaId, int pagina, int tamano) {
        return auditoriaService.listarPorTienda(tiendaId, ACCION, pagina, tamano);
    }

    static String detalle(DescarteVentaOffline descarte) {
        String lineas = descarte.lineas().stream()
                .map(l -> "%s (#%d) x %s a Q %s".formatted(
                        l.nombre(), l.productoId(), l.cantidad().stripTrailingZeros().toPlainString(),
                        dinero(l.precioUnitario())))
                .collect(Collectors.joining("; "));
        String motivo = descarte.motivo() == null || descarte.motivo().isBlank() ? "sin motivo" : descarte.motivo();
        return "Total Q %s, %s. Creada offline: %s. Descartada: %s. Motivo: %s. Líneas: %s".formatted(
                dinero(descarte.total()), descarte.metodoPago(), descarte.creadaEn(), descarte.descartadaEn(),
                motivo, lineas);
    }

    private static String dinero(BigDecimal monto) {
        return monto.setScale(2, RoundingMode.HALF_UP).toPlainString();
    }
}
