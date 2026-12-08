package com.ais.marketbackend.ventas.api.controllers;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.ais.marketbackend.auditoria.application.dtos.AuditEventResumen;
import com.ais.marketbackend.auditoria.domain.model.ResultadoAuditoria;
import com.ais.marketbackend.seguridad.application.dtos.UsuarioResumen;
import com.ais.marketbackend.seguridad.application.services.interfaces.UsuarioService;
import com.ais.marketbackend.seguridad.domain.model.EstadoUsuario;
import com.ais.marketbackend.shared.domain.Pagina;
import com.ais.marketbackend.shared.exceptions.GlobalExceptionHandler;
import com.ais.marketbackend.ventas.application.dtos.DescarteVentaOffline;
import com.ais.marketbackend.ventas.application.services.interfaces.VentaDescartadaOfflineService;
import io.micrometer.core.instrument.simple.SimpleMeterRegistry;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.http.MediaType;
import org.springframework.security.core.Authentication;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

class VentaDescartadaOfflineControllerTest {

    private static final String CUERPO = """
            {"correlationId":"corr-1","total":"25.50","metodoPago":"EFECTIVO",
             "creadaEn":"2026-12-07T10:00:00Z","descartadaEn":"2026-12-07T12:00:00Z",
             "motivo":"Producto no vendible",
             "lineas":[{"productoId":10,"nombre":"Arroz","cantidad":"2","precioUnitario":"10.00"}]}
            """;

    private VentaDescartadaOfflineService service;
    private MockMvc mockMvc;
    private Authentication authentication;

    @BeforeEach
    void setUp() {
        service = mock(VentaDescartadaOfflineService.class);
        UsuarioService usuarioService = mock(UsuarioService.class);
        mockMvc = MockMvcBuilders.standaloneSetup(new VentaDescartadaOfflineController(service, usuarioService))
                .setControllerAdvice(new GlobalExceptionHandler(new SimpleMeterRegistry(), (tipo, correlationId, detalle) -> { }))
                .build();
        authentication = mock(Authentication.class);
        when(authentication.getName()).thenReturn("vendedor1");
        when(usuarioService.obtenerPorUsername("vendedor1"))
                .thenReturn(new UsuarioResumen(3L, "vendedor1", EstadoUsuario.ACTIVO, null, null, null));
    }

    @Test
    void registrarDevuelve204YPasaLosDatosAlServicio() throws Exception {
        mockMvc.perform(post("/api/v1/ventas/tiendas/1/descartadas-offline")
                        .principal(authentication)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(CUERPO))
                .andExpect(status().isNoContent());

        ArgumentCaptor<DescarteVentaOffline> captor = ArgumentCaptor.forClass(DescarteVentaOffline.class);
        verify(service).registrar(eq(1L), eq(3L), eq("vendedor1"), captor.capture());
        DescarteVentaOffline descarte = captor.getValue();
        assertThat(descarte.correlationId()).isEqualTo("corr-1");
        assertThat(descarte.total()).isEqualByComparingTo(new BigDecimal("25.50"));
        assertThat(descarte.lineas()).singleElement()
                .satisfies(l -> assertThat(l.nombre()).isEqualTo("Arroz"));
    }

    @Test
    void listarDevuelveLasDescartadasDeLaTienda() throws Exception {
        when(service.listar(1L, 0, 20)).thenReturn(new Pagina<>(
                List.of(new AuditEventResumen(
                        9L, Instant.parse("2026-12-07T12:00:00Z"), 3L, "vendedor1", 1L,
                        "VENTA_OFFLINE_DESCARTADA", "VENTA", null, ResultadoAuditoria.EXITO, "corr-1",
                        "Total Q 25.50")),
                0, 20, 1, 1));

        mockMvc.perform(get("/api/v1/ventas/tiendas/1/descartadas-offline"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].usuario").value("vendedor1"))
                .andExpect(jsonPath("$.contenido[0].detalle").value("Total Q 25.50"))
                .andExpect(jsonPath("$.totalElementos").value(1));
    }

    @Test
    void sinLineasDevuelve400() throws Exception {
        mockMvc.perform(post("/api/v1/ventas/tiendas/1/descartadas-offline")
                        .principal(authentication)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(CUERPO.replaceAll("\"lineas\":\\[.*]", "\"lineas\":[]")))
                .andExpect(status().isBadRequest());

        verify(service, never()).registrar(any(), any(), any(), any());
    }
}
