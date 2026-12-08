package com.ais.marketbackend.ventas.application.services;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.ais.marketbackend.auditoria.application.services.interfaces.AuditoriaService;
import com.ais.marketbackend.auditoria.domain.model.AuditEvent;
import com.ais.marketbackend.auditoria.domain.model.ResultadoAuditoria;
import com.ais.marketbackend.auditoria.domain.service.AuditoriaRegistrador;
import com.ais.marketbackend.ventas.application.dtos.DescarteVentaOffline;
import com.ais.marketbackend.ventas.application.services.impl.VentaDescartadaOfflineServiceImpl;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

class VentaDescartadaOfflineServiceImplTest {

    private AuditoriaRegistrador registrador;
    private AuditoriaService auditoriaService;
    private VentaDescartadaOfflineServiceImpl service;

    @BeforeEach
    void setUp() {
        registrador = mock(AuditoriaRegistrador.class);
        auditoriaService = mock(AuditoriaService.class);
        service = new VentaDescartadaOfflineServiceImpl(registrador, auditoriaService);
    }

    @Test
    void registraUnEventoDeAuditoriaConElDetalleDeLaVenta() {
        service.registrar(1L, 3L, "vendedor1", descarte());

        ArgumentCaptor<AuditEvent> captor = ArgumentCaptor.forClass(AuditEvent.class);
        verify(registrador).registrar(captor.capture());
        AuditEvent evento = captor.getValue();
        assertThat(evento.getAccion()).isEqualTo("VENTA_OFFLINE_DESCARTADA");
        assertThat(evento.getEntidad()).isEqualTo("VENTA");
        assertThat(evento.getTiendaId()).isEqualTo(1L);
        assertThat(evento.getActorId()).isEqualTo(3L);
        assertThat(evento.getActorUsername()).isEqualTo("vendedor1");
        assertThat(evento.getCorrelationId()).isEqualTo("corr-1");
        assertThat(evento.getResultado()).isEqualTo(ResultadoAuditoria.EXITO);
        assertThat(evento.getDetalle())
                .contains("Total Q 25.50")
                .contains("EFECTIVO")
                .contains("Producto no vendible")
                .contains("Arroz (#10) x 2 a Q 10.00")
                .contains("Queso (#11) x 0.5 a Q 11.00");
    }

    @Test
    void unReintentoDelMismoDescarteNoDuplicaLaFila() {
        when(registrador.yaRegistrado("VENTA_OFFLINE_DESCARTADA", 1L, "corr-1")).thenReturn(true);

        service.registrar(1L, 3L, "vendedor1", descarte());

        verify(registrador, never()).registrar(any());
    }

    @Test
    void sinMotivoLoIndicaEnElDetalle() {
        DescarteVentaOffline sinMotivo = new DescarteVentaOffline(
                "corr-2", new BigDecimal("5"), "TARJETA", Instant.parse("2026-12-07T10:00:00Z"),
                Instant.parse("2026-12-07T12:00:00Z"), null,
                List.of(new DescarteVentaOffline.Linea(10L, "Arroz", BigDecimal.ONE, new BigDecimal("5"))));

        service.registrar(1L, 3L, "vendedor1", sinMotivo);

        ArgumentCaptor<AuditEvent> captor = ArgumentCaptor.forClass(AuditEvent.class);
        verify(registrador).registrar(captor.capture());
        assertThat(captor.getValue().getDetalle()).contains("Motivo: sin motivo");
    }

    private static DescarteVentaOffline descarte() {
        return new DescarteVentaOffline(
                "corr-1", new BigDecimal("25.5"), "EFECTIVO", Instant.parse("2026-12-07T10:00:00Z"),
                Instant.parse("2026-12-07T12:00:00Z"), "Producto no vendible",
                List.of(
                        new DescarteVentaOffline.Linea(10L, "Arroz", new BigDecimal("2.000"), new BigDecimal("10")),
                        new DescarteVentaOffline.Linea(11L, "Queso", new BigDecimal("0.500"), new BigDecimal("11"))));
    }
}
