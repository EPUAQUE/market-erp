package com.ais.marketbackend.inventario.api.controllers;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.ais.marketbackend.compras.application.dtos.CompraResumen;
import com.ais.marketbackend.compras.application.services.interfaces.CompraService;
import com.ais.marketbackend.compras.domain.model.EstadoCompra;
import com.ais.marketbackend.inventario.api.mappers.InventarioApiMapper;
import com.ais.marketbackend.inventario.application.dtos.ExistenciaTiendaResumen;
import com.ais.marketbackend.inventario.application.dtos.IngresoTiendaResumen;
import com.ais.marketbackend.inventario.application.dtos.InventarioResumen;
import com.ais.marketbackend.inventario.application.dtos.MovimientoInventarioResumen;
import com.ais.marketbackend.inventario.application.services.interfaces.InventarioService;
import com.ais.marketbackend.inventario.domain.exception.MovimientoNoPermitidoException;
import com.ais.marketbackend.inventario.domain.model.TipoMovimiento;
import com.ais.marketbackend.proveedores.application.dtos.ProveedorResumen;
import com.ais.marketbackend.proveedores.application.services.interfaces.ProveedorService;
import com.ais.marketbackend.proveedores.domain.model.EstadoProveedor;
import com.ais.marketbackend.shared.domain.Pagina;
import com.ais.marketbackend.shared.exceptions.GlobalExceptionHandler;
import io.micrometer.core.instrument.simple.SimpleMeterRegistry;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

class InventarioControllerTest {

    private InventarioService inventarioService;
    private CompraService compraService;
    private ProveedorService proveedorService;
    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        inventarioService = mock(InventarioService.class);
        compraService = mock(CompraService.class);
        proveedorService = mock(ProveedorService.class);
        InventarioController controller =
                new InventarioController(inventarioService, new InventarioApiMapper(compraService, proveedorService),
                        mock(com.ais.marketbackend.productos.application.services.interfaces.CantidadProductoService.class));
        mockMvc = MockMvcBuilders.standaloneSetup(controller)
                .setControllerAdvice(new GlobalExceptionHandler(new SimpleMeterRegistry(), (tipo, correlationId, detalle) -> { }))
                .build();
    }

    @Test
    void listarDevuelveInventarioDeLaTiendaPaginado() throws Exception {
        when(inventarioService.listarPorTienda(1L, 0, 20)).thenReturn(new Pagina<>(
                List.of(new InventarioResumen(1L, 1L, 2L, new BigDecimal("10.000"), new BigDecimal("5.0000"))),
                0, 20, 1, 1));

        mockMvc.perform(get("/api/v1/inventario/tiendas/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].existenciaActual").value("10"))
                .andExpect(jsonPath("$.contenido[0].costoPromedioActual").value("5.0000"));
    }

    @Test
    void obtenerPorGrupoDevuelveExistenciaDeCadaTiendaDelGrupo() throws Exception {
        when(inventarioService.listarExistenciaPorGrupo(1L, 2L)).thenReturn(List.of(
                new ExistenciaTiendaResumen(1L, "Tienda Central", new BigDecimal("10.000")),
                new ExistenciaTiendaResumen(2L, "Tienda Norte", BigDecimal.ZERO)));

        mockMvc.perform(get("/api/v1/inventario/tiendas/1/productos/2/grupo"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].tiendaNombre").value("Tienda Central"))
                .andExpect(jsonPath("$[0].existenciaActual").value("10"))
                .andExpect(jsonPath("$[1].tiendaNombre").value("Tienda Norte"))
                .andExpect(jsonPath("$[1].existenciaActual").value("0"));
    }

    @Test
    void obtenerUltimosIngresosPorGrupoResuelveProveedorPorCadaIngreso() throws Exception {
        when(inventarioService.listarUltimosIngresosPorGrupo(1L, 2L)).thenReturn(List.of(
                new IngresoTiendaResumen(
                        2L, "Tienda Norte", Instant.parse("2026-02-01T00:00:00Z"), new BigDecimal("20"),
                        new BigDecimal("4.50"), 200L),
                new IngresoTiendaResumen(
                        1L, "Tienda Central", Instant.parse("2026-01-01T00:00:00Z"), new BigDecimal("10"),
                        new BigDecimal("3.00"), 100L)));
        when(compraService.obtener(2L, 200L)).thenReturn(
                new CompraResumen(200L, 3L, 2L, Instant.now(), EstadoCompra.RECIBIDA, List.of(), BigDecimal.TEN));
        when(compraService.obtener(1L, 100L)).thenReturn(
                new CompraResumen(100L, 4L, 1L, Instant.now(), EstadoCompra.RECIBIDA, List.of(), BigDecimal.TEN));
        when(proveedorService.obtener(3L)).thenReturn(Optional.of(
                new ProveedorResumen(3L, "NIT1", "Distribuidora Norte", null, null, null, EstadoProveedor.ACTIVO)));
        when(proveedorService.obtener(4L)).thenReturn(Optional.of(
                new ProveedorResumen(4L, "NIT2", "Distribuidora Central", null, null, null, EstadoProveedor.ACTIVO)));

        mockMvc.perform(get("/api/v1/inventario/tiendas/1/productos/2/ingresos/grupo"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].tiendaNombre").value("Tienda Norte"))
                .andExpect(jsonPath("$[0].costoUnitario").value("4.50"))
                .andExpect(jsonPath("$[0].proveedorNombre").value("Distribuidora Norte"))
                .andExpect(jsonPath("$[1].tiendaNombre").value("Tienda Central"))
                .andExpect(jsonPath("$[1].proveedorNombre").value("Distribuidora Central"));
    }

    @Test
    void listarMovimientosDevuelveKardexPaginado() throws Exception {
        when(inventarioService.listarMovimientos(1L, 2L, 0, 20)).thenReturn(new Pagina<>(List.of(
                new MovimientoInventarioResumen(1L, Instant.parse("2026-01-01T00:00:00Z"), 1L, 2L,
                        new BigDecimal("10.000"), new BigDecimal("5.0000"), TipoMovimiento.COMPRA, 7L)), 0, 20, 1, 1));
        when(compraService.obtener(1L, 7L)).thenReturn(
                new CompraResumen(7L, 3L, 1L, Instant.now(), EstadoCompra.RECIBIDA, List.of(), BigDecimal.TEN));
        when(proveedorService.obtener(3L)).thenReturn(Optional.of(
                new ProveedorResumen(3L, "NIT123", "Distribuidora Test", null, null, null, EstadoProveedor.ACTIVO)));

        mockMvc.perform(get("/api/v1/inventario/tiendas/1/productos/2/movimientos"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].tipoMovimiento").value("COMPRA"))
                .andExpect(jsonPath("$.contenido[0].proveedorNombre").value("Distribuidora Test"));
    }

    @Test
    void listarMovimientosDeVentaNoResuelveProveedor() throws Exception {
        when(inventarioService.listarMovimientos(1L, 2L, 0, 20)).thenReturn(new Pagina<>(List.of(
                new MovimientoInventarioResumen(1L, Instant.parse("2026-01-01T00:00:00Z"), 1L, 2L,
                        new BigDecimal("4.000"), new BigDecimal("5.0000"), TipoMovimiento.VENTA, 9L)), 0, 20, 1, 1));

        mockMvc.perform(get("/api/v1/inventario/tiendas/1/productos/2/movimientos"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].tipoMovimiento").value("VENTA"))
                .andExpect(jsonPath("$.contenido[0].proveedorNombre").doesNotExist());
    }

    @Test
    void registrarMovimientoDevuelve201() throws Exception {
        when(inventarioService.registrarMovimiento(1L, 2L, new BigDecimal("10"), new BigDecimal("5.00"), TipoMovimiento.AJUSTE_POSITIVO))
                .thenReturn(new InventarioResumen(1L, 1L, 2L, new BigDecimal("10.000"), new BigDecimal("5.0000")));

        mockMvc.perform(post("/api/v1/inventario/tiendas/1/movimientos")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"productoId\":2,\"cantidad\":10,\"costoUnitario\":5.00,\"tipoMovimiento\":\"AJUSTE_POSITIVO\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.existenciaActual").value("10"));
    }

    @Test
    void registrarMovimientoNoPermitidoDevuelve400() throws Exception {
        when(inventarioService.registrarMovimiento(any(), any(), any(), any(), any()))
                .thenThrow(new MovimientoNoPermitidoException("no permitido"));

        mockMvc.perform(post("/api/v1/inventario/tiendas/1/movimientos")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"productoId\":2,\"cantidad\":10,\"costoUnitario\":5.00,\"tipoMovimiento\":\"AJUSTE_NEGATIVO\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("MOVIMIENTO_NO_PERMITIDO"));
    }

    @Test
    void registrarMovimientoConCantidadNegativaDevuelve400() throws Exception {
        mockMvc.perform(post("/api/v1/inventario/tiendas/1/movimientos")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"productoId\":2,\"cantidad\":-1,\"costoUnitario\":5.00,\"tipoMovimiento\":\"AJUSTE_POSITIVO\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("VALIDATION_ERROR"));
    }
    @org.junit.jupiter.params.ParameterizedTest
    @org.junit.jupiter.params.provider.ValueSource(strings = {
            "COMPRA", "VENTA", "TRASLADO_ENTRADA", "TRASLADO_SALIDA", "DEVOLUCION_CLIENTE", "DEVOLUCION_PROVEEDOR"})
    void registrarMovimientoManualDeTipoNoAjusteDevuelve400SinTocarInventario(String tipo) throws Exception {
        mockMvc.perform(post("/api/v1/inventario/tiendas/1/movimientos")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"productoId\":2,\"cantidad\":10,\"costoUnitario\":5.00,\"tipoMovimiento\":\""
                                + tipo + "\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("MOVIMIENTO_NO_PERMITIDO"));
        org.mockito.Mockito.verifyNoInteractions(inventarioService);
    }
}
