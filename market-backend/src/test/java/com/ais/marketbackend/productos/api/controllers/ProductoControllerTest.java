package com.ais.marketbackend.productos.api.controllers;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.ais.marketbackend.productos.api.dtos.responses.ProductoResponse;
import com.ais.marketbackend.productos.api.mappers.ProductoApiMapper;
import com.ais.marketbackend.productos.application.dtos.ProductoResumen;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoImportacionService;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoService;
import com.ais.marketbackend.productos.domain.exception.ImagenInvalidaException;
import com.ais.marketbackend.productos.domain.exception.ProductoDuplicadoException;
import com.ais.marketbackend.productos.infrastructure.storage.ImagenProductoAlmacenamientoService;
import com.ais.marketbackend.shared.domain.Pagina;
import com.ais.marketbackend.shared.exceptions.GlobalExceptionHandler;
import io.micrometer.core.instrument.simple.SimpleMeterRegistry;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

class ProductoControllerTest {

    private ProductoService productoService;
    private ProductoImportacionService productoImportacionService;
    private ImagenProductoAlmacenamientoService imagenAlmacenamientoService;
    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        productoService = mock(ProductoService.class);
        productoImportacionService = mock(ProductoImportacionService.class);
        imagenAlmacenamientoService = mock(ImagenProductoAlmacenamientoService.class);
        ProductoApiMapper mapper = resumen -> ProductoResponse.builder()
                .id(resumen.id())
                .codigoInterno(resumen.codigoInterno())
                .codigoBarras(resumen.codigoBarras())
                .nombre(resumen.nombre())
                .descripcion(resumen.descripcion())
                .descripcionCorta(resumen.descripcionCorta())
                .categoriaId(resumen.categoriaId())
                .marcaId(resumen.marcaId())
                .unidadMedidaId(resumen.unidadMedidaId())
                .imagenUrl(resumen.imagenUrl())
                .activo(resumen.activo())
                .build();

        ProductoController controller = new ProductoController(
                productoService, productoImportacionService, mapper, imagenAlmacenamientoService);
        mockMvc = MockMvcBuilders.standaloneSetup(controller)
                .setControllerAdvice(new GlobalExceptionHandler(new SimpleMeterRegistry(), (tipo, correlationId, detalle) -> { }))
                .build();
    }

    @Test
    void listarDevuelveLosProductosPaginados() throws Exception {
        when(productoService.listar(0, 20)).thenReturn(new Pagina<>(
                List.of(new ProductoResumen(1L, "P001", null, "Leche", null, null, 1L, 2L, 3L, null, true)), 0, 20, 1,
                1));

        mockMvc.perform(get("/api/v1/productos"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.contenido[0].codigoInterno").value("P001"));
    }

    @Test
    void obtenerDevuelveElProducto() throws Exception {
        when(productoService.obtener(1L))
                .thenReturn(new ProductoResumen(1L, "P001", null, "Leche", null, null, 1L, 2L, 3L, null, true));

        mockMvc.perform(get("/api/v1/productos/1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.codigoInterno").value("P001"));
    }

    @Test
    void crearDevuelve201() throws Exception {
        when(productoService.crear(anyString(), any(), anyString(), any(), any(), any(), any(), any(), any()))
                .thenReturn(new ProductoResumen(2L, "P002", null, "Azúcar", null, null, 1L, 2L, 3L, null, true));

        mockMvc.perform(post("/api/v1/productos")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"codigoInterno\":\"P002\",\"nombre\":\"Azúcar\",\"categoriaId\":1,"
                                + "\"marcaId\":2,\"unidadMedidaId\":3}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.codigoInterno").value("P002"));
    }

    @Test
    void crearDuplicadoDevuelve409() throws Exception {
        when(productoService.crear(anyString(), any(), anyString(), any(), any(), any(), any(), any(), any()))
                .thenThrow(new ProductoDuplicadoException("P001"));

        mockMvc.perform(post("/api/v1/productos")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"codigoInterno\":\"P001\",\"nombre\":\"Leche\",\"categoriaId\":1,"
                                + "\"marcaId\":2,\"unidadMedidaId\":3}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.error").value("PRODUCTO_DUPLICADO"));
    }

    @Test
    void crearConCuerpoInvalidoDevuelve400() throws Exception {
        mockMvc.perform(post("/api/v1/productos")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"codigoInterno\":\"\",\"nombre\":\"\"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void subirImagenDevuelveElProductoConLaNuevaUrl() throws Exception {
        MockMultipartFile archivo = new MockMultipartFile("archivo", "foto.jpg", "image/jpeg", new byte[]{1, 2, 3});
        when(productoService.obtener(1L)).thenReturn(new ProductoResumen(1L, "P001", null, "Leche", null, null, 1L, 2L, 3L,
                "/api/v1/productos/imagenes/vieja.jpg", true));
        when(imagenAlmacenamientoService.guardar(any())).thenReturn("/api/v1/productos/imagenes/abc.jpg");
        when(productoService.actualizarImagen(1L, "/api/v1/productos/imagenes/abc.jpg")).thenReturn(
                new ProductoResumen(1L, "P001", null, "Leche", null, null, 1L, 2L, 3L,
                        "/api/v1/productos/imagenes/abc.jpg", true));

        mockMvc.perform(multipart("/api/v1/productos/1/imagen").file(archivo))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.imagenUrl").value("/api/v1/productos/imagenes/abc.jpg"));
        org.mockito.Mockito.verify(imagenAlmacenamientoService).eliminar("/api/v1/productos/imagenes/vieja.jpg");
    }

    @Test
    void subirImagenConFormatoInvalidoDevuelve400() throws Exception {
        MockMultipartFile archivo = new MockMultipartFile("archivo", "doc.pdf", "application/pdf", new byte[]{1});
        when(productoService.obtener(1L)).thenReturn(new ProductoResumen(1L, "P001", null, "Leche", null, null, 1L, 2L, 3L,
                null, true));
        when(imagenAlmacenamientoService.guardar(any())).thenThrow(
                new ImagenInvalidaException("Formato no permitido — use JPG, PNG o WEBP."));

        mockMvc.perform(multipart("/api/v1/productos/1/imagen").file(archivo))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.error").value("IMAGEN_INVALIDA"));
    }
    @Test
    void subirImagenSiFallaAlActualizarBorraLaNuevaYConservaLaAnterior() throws Exception {
        MockMultipartFile archivo = new MockMultipartFile("archivo", "foto.jpg", "image/jpeg", new byte[]{1, 2, 3});
        when(productoService.obtener(1L)).thenReturn(new ProductoResumen(1L, "P001", null, "Leche", null, null, 1L, 2L, 3L,
                "/api/v1/productos/imagenes/vieja.jpg", true));
        when(imagenAlmacenamientoService.guardar(any())).thenReturn("/api/v1/productos/imagenes/nueva.jpg");
        when(productoService.actualizarImagen(any(), any()))
                .thenThrow(new com.ais.marketbackend.shared.exceptions.ResourceNotFoundException("no"));

        mockMvc.perform(multipart("/api/v1/productos/1/imagen").file(archivo))
                .andExpect(status().isNotFound());
        org.mockito.Mockito.verify(imagenAlmacenamientoService).eliminar("/api/v1/productos/imagenes/nueva.jpg");
        org.mockito.Mockito.verify(imagenAlmacenamientoService, org.mockito.Mockito.never())
                .eliminar("/api/v1/productos/imagenes/vieja.jpg");
    }

    @org.junit.jupiter.params.ParameterizedTest
    @org.junit.jupiter.params.provider.ValueSource(strings = {
            "javascript:alert(1)", "data:image/png;base64,AAAA", "texto cualquiera", "/otra/ruta/foto.jpg"})
    void crearConImagenUrlNoPermitidaDevuelve400(String imagenUrl) throws Exception {
        mockMvc.perform(post("/api/v1/productos")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"codigoInterno\":\"P001\",\"nombre\":\"Leche\",\"categoriaId\":1,\"marcaId\":2,"
                                + "\"unidadMedidaId\":3,\"imagenUrl\":\"" + imagenUrl + "\"}"))
                .andExpect(status().isBadRequest());
        org.mockito.Mockito.verifyNoInteractions(productoService);
    }
}
