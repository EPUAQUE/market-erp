package com.ais.marketbackend.ventas.application.services;

import static org.assertj.core.api.Assertions.assertThat;

import com.ais.marketbackend.auditoria.application.dtos.AuditEventResumen;
import com.ais.marketbackend.auditoria.application.services.interfaces.AuditoriaService;
import com.ais.marketbackend.ventas.application.dtos.DescarteVentaOffline;
import com.ais.marketbackend.ventas.application.services.interfaces.VentaDescartadaOfflineService;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.context.ActiveProfiles;
import org.testcontainers.containers.PostgreSQLContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;

/**
 * La app reenvía el descarte hasta recibir respuesta: contra Postgres real, el mismo
 * {@code correlationId} queda una sola vez en {@code audit_event}, y el filtro por
 * acción del listado de auditoría lo encuentra.
 */
@SpringBootTest
@Testcontainers
@ActiveProfiles("test")
class VentaDescartadaOfflineIT {

    @Container
    @ServiceConnection
    static PostgreSQLContainer<?> postgres = new PostgreSQLContainer<>("postgres:16-alpine");

    @Autowired
    private VentaDescartadaOfflineService service;
    @Autowired
    private AuditoriaService auditoriaService;

    // El listado exige alcance de tienda (AutorizacionTiendaService): se simula el
    // admin sembrado por AdminUserSeeder (perfil test), como en CajaConcurrenciaIT.
    @BeforeEach
    void autenticar() {
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken("admin", null, List.of()));
    }

    @AfterEach
    void limpiar() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void elMismoDescarteEnviadoDosVecesQuedaUnaSolaVez() {
        DescarteVentaOffline descarte = new DescarteVentaOffline(
                "corr-it-1", new BigDecimal("20.00"), "EFECTIVO", Instant.parse("2026-12-07T10:00:00Z"),
                Instant.parse("2026-12-07T12:00:00Z"), "Producto no vendible",
                List.of(new DescarteVentaOffline.Linea(10L, "Arroz", new BigDecimal("2"), new BigDecimal("10.00"))));

        service.registrar(77L, null, "vendedor1", descarte);
        service.registrar(77L, null, "vendedor1", descarte);

        List<AuditEventResumen> eventos =
                auditoriaService.listarPorTienda(77L, "VENTA_OFFLINE_DESCARTADA", 0, 20).contenido();
        assertThat(eventos).singleElement().satisfies(e -> {
            assertThat(e.correlationId()).isEqualTo("corr-it-1");
            assertThat(e.actorUsername()).isEqualTo("vendedor1");
            assertThat(e.detalle()).contains("Arroz (#10) x 2 a Q 10.00");
        });
        assertThat(auditoriaService.listarPorTienda(77L, "OTRA_ACCION", 0, 20).contenido()).isEmpty();
        assertThat(service.listar(77L, 0, 20).contenido()).hasSize(1);
        assertThat(service.listar(78L, 0, 20).contenido()).isEmpty();
    }
}
