package com.ais.marketbackend.productos.api.controllers;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.ais.marketbackend.productos.api.dtos.responses.ProductoResponse;
import com.ais.marketbackend.productos.api.mappers.ProductoApiMapper;
import com.ais.marketbackend.productos.api.mappers.ProductoTiendaApiMapper;
import com.ais.marketbackend.productos.application.dtos.AltaRapidaResultado;
import com.ais.marketbackend.productos.application.dtos.ConsultaCodigoBarras;
import com.ais.marketbackend.productos.application.dtos.DatosProductoExterno;
import com.ais.marketbackend.productos.application.dtos.PrecioTiendaGrupo;
import com.ais.marketbackend.productos.application.dtos.ProductoResumen;
import com.ais.marketbackend.productos.application.dtos.ProductoTiendaResumen;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoAltaRapidaService;
import com.ais.marketbackend.shared.exceptions.GlobalExceptionHandler;
import io.micrometer.core.instrument.simple.SimpleMeterRegistry;
import java.math.BigDecimal;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

class ProductoAltaRapidaControllerTest {

    private ProductoAltaRapidaService servicio;
    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        servicio = mock(ProductoAltaRapidaService.class);
        ProductoApiMapper mapper = r -> ProductoResponse.builder()
                .id(r.id()).codigoInterno(r.codigoInterno()).codigoBarras(r.codigoBarras()).nombre(r.nombre())
                .categoriaId(r.categoriaId()).marcaId(r.marcaId()).unidadMedidaId(r.unidadMedidaId())
                .imagenUrl(r.imagenUrl()).activo(r.activo()).build();
        ProductoAltaRapidaController controller =
                new ProductoAltaRapidaController(servicio, mapper, new ProductoTiendaApiMapper());
        mockMvc = MockMvcBuilders.standaloneSetup(controller)
                .setControllerAdvice(new GlobalExceptionHandler(new SimpleMeterRegistry(), (t, c, d) -> { }))
                .build();
    }

    @Test
    void consultaDeCodigoNuevoDevuelveLaSugerencia() throws Exception {
        when(servicio.consultar("7406359000983", 1L)).thenReturn(new ConsultaCodigoBarras(null, null,
                new DatosProductoExterno("Gallina Picante", "Han RAn", "70g", "https://images.openfoodfacts.org/x.jpg",
                        "Open Food Facts"), List.of(), new BigDecimal("0.30")));

        mockMvc.perform(get("/api/v1/productos/alta-rapida/consulta")
                        .param("codigoBarras", "7406359000983").param("tiendaId", "1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.existente").doesNotExist())
                .andExpect(jsonPath("$.sugerencia.nombre").value("Gallina Picante"))
                .andExpect(jsonPath("$.sugerencia.marca").value("Han RAn"));
    }

    @Test
    void consultaDeCodigoExistenteDevuelveProductoYPrecio() throws Exception {
        when(servicio.consultar("750", 1L)).thenReturn(new ConsultaCodigoBarras(
                new ProductoResumen(10L, "P1", "750", "Leche", null, null, 1L, 2L, 3L, null, true),
                new ProductoTiendaResumen(5L, 10L, 1L, new BigDecimal("12.50"), BigDecimal.ZERO, BigDecimal.ZERO,
                        true, true, true),
                null, List.of(new PrecioTiendaGrupo(2L, "Zona 10", new BigDecimal("8.50"))),
                new BigDecimal("0.30")));

        mockMvc.perform(get("/api/v1/productos/alta-rapida/consulta")
                        .param("codigoBarras", "750").param("tiendaId", "1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.existente.id").value(10))
                .andExpect(jsonPath("$.configuracionTienda.precioVenta").value("12.50"))
                .andExpect(jsonPath("$.preciosGrupo[0].tiendaNombre").value("Zona 10"))
                .andExpect(jsonPath("$.preciosGrupo[0].precioVenta").value("8.50"))
                .andExpect(jsonPath("$.margenSugerido").value("0.30"));
    }

    @Test
    void crearDevuelve201ConProductoYConfiguracion() throws Exception {
        when(servicio.crear(eq("7406359000983"), eq("7406359000983"), eq("Gallina Picante 70g"), any(), eq(1L),
                eq(2L), eq(3L), any(), eq(1L), any())).thenReturn(new AltaRapidaResultado(
                new ProductoResumen(10L, "7406359000983", "7406359000983", "Gallina Picante 70g", null, null, 1L, 2L,
                        3L, null, true),
                new ProductoTiendaResumen(5L, 10L, 1L, new BigDecimal("5.00"), BigDecimal.ZERO, BigDecimal.ZERO, true,
                        true, true)));

        mockMvc.perform(post("/api/v1/productos/alta-rapida")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("""
                                {"codigoInterno":"7406359000983","codigoBarras":"7406359000983",
                                 "nombre":"Gallina Picante 70g","categoriaId":1,"marcaId":2,"unidadMedidaId":3,
                                 "tiendaId":1,"precioVenta":"5.00","imagenUrl":null}
                                """))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.producto.id").value(10))
                .andExpect(jsonPath("$.configuracionTienda.precioVenta").value("5.00"));
    }

    @Test
    void siguienteCodigoInternoDevuelveElCodigo() throws Exception {
        when(servicio.siguienteCodigoInterno()).thenReturn("2000000000015");

        mockMvc.perform(get("/api/v1/productos/alta-rapida/codigo-interno-siguiente"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.codigoBarras").value("2000000000015"));
    }
}
