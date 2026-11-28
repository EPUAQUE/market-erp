package com.ais.marketbackend.productos.application.services;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyBoolean;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.ais.marketbackend.productos.application.dtos.AltaRapidaResultado;
import com.ais.marketbackend.productos.application.dtos.ConsultaCodigoBarras;
import com.ais.marketbackend.productos.application.dtos.DatosProductoExterno;
import com.ais.marketbackend.productos.application.dtos.ProductoResumen;
import com.ais.marketbackend.productos.application.dtos.ProductoTiendaResumen;
import com.ais.marketbackend.productos.application.services.impl.ProductoAltaRapidaServiceImpl;
import com.ais.marketbackend.productos.application.services.interfaces.CatalogoExternoProductos;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoService;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoTiendaService;
import com.ais.marketbackend.seguridad.application.services.interfaces.AutorizacionTiendaService;
import java.math.BigDecimal;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.access.AccessDeniedException;

class ProductoAltaRapidaServiceImplTest {

    private static final ProductoResumen PRODUCTO = new ProductoResumen(
            10L, "7501055363513", "7501055363513", "Coca-Cola 600 ml", null, null, 1L, 2L, 3L, null, true);

    private static final ProductoTiendaResumen CONFIG = new ProductoTiendaResumen(
            5L, 10L, 1L, new BigDecimal("8.00"), BigDecimal.ZERO, BigDecimal.ZERO, true, true, true);

    private ProductoService productoService;
    private ProductoTiendaService productoTiendaService;
    private CatalogoExternoProductos catalogoExterno;
    private AutorizacionTiendaService autorizacionTiendaService;
    private ProductoAltaRapidaServiceImpl servicio;

    @BeforeEach
    void setUp() {
        productoService = mock(ProductoService.class);
        productoTiendaService = mock(ProductoTiendaService.class);
        catalogoExterno = mock(CatalogoExternoProductos.class);
        autorizacionTiendaService = mock(AutorizacionTiendaService.class);
        servicio = new ProductoAltaRapidaServiceImpl(
                productoService, productoTiendaService, catalogoExterno, autorizacionTiendaService);
    }

    @Test
    void consultarCodigoExistenteNoLlamaAlCatalogoExterno() {
        when(productoService.buscarPorCodigoBarras("7501055363513")).thenReturn(Optional.of(PRODUCTO));
        when(productoTiendaService.obtener(10L, 1L)).thenReturn(Optional.of(CONFIG));

        ConsultaCodigoBarras consulta = servicio.consultar(" 7501055363513 ", 1L);

        assertThat(consulta.existente()).isEqualTo(PRODUCTO);
        assertThat(consulta.configuracionTienda()).isEqualTo(CONFIG);
        assertThat(consulta.sugerencia()).isNull();
        verify(catalogoExterno, never()).buscar(anyString());
    }

    @Test
    void consultarCodigoNuevoDevuelveLaSugerenciaExterna() {
        DatosProductoExterno sugerencia =
                new DatosProductoExterno("Galletas Maria", "Gamesa", "170 g", null, "Open Food Facts");
        when(productoService.buscarPorCodigoBarras("7501000111206")).thenReturn(Optional.empty());
        when(catalogoExterno.buscar("7501000111206")).thenReturn(Optional.of(sugerencia));

        ConsultaCodigoBarras consulta = servicio.consultar("7501000111206", 1L);

        assertThat(consulta.existente()).isNull();
        assertThat(consulta.sugerencia()).isEqualTo(sugerencia);
    }

    @Test
    void consultarExigeAccesoALaTienda() {
        doThrow(new AccessDeniedException("x")).when(autorizacionTiendaService).exigirAcceso(9L);

        assertThatThrownBy(() -> servicio.consultar("7501000111206", 9L)).isInstanceOf(AccessDeniedException.class);
        verify(catalogoExterno, never()).buscar(anyString());
    }

    @Test
    void crearConPrecioAsignaElProductoALaTienda() {
        when(productoService.crear("7501055363513", "7501055363513", "Coca-Cola 600 ml", null, null,
                1L, 2L, 3L, null)).thenReturn(PRODUCTO);
        when(productoTiendaService.asignar(10L, 1L, new BigDecimal("8.00"), BigDecimal.ZERO, BigDecimal.ZERO,
                true, true)).thenReturn(CONFIG);

        AltaRapidaResultado resultado = servicio.crear(" 7501055363513 ", "7501055363513", "Coca-Cola 600 ml ",
                "  ", 1L, 2L, 3L, "", 1L, new BigDecimal("8.00"));

        assertThat(resultado.producto()).isEqualTo(PRODUCTO);
        assertThat(resultado.configuracionTienda()).isEqualTo(CONFIG);
    }

    @Test
    void crearSinPrecioNoAsignaATienda() {
        when(productoService.crear(anyString(), any(), anyString(), any(), any(), anyLong(), anyLong(), anyLong(),
                any())).thenReturn(PRODUCTO);

        AltaRapidaResultado resultado = servicio.crear(
                "P1", "7501055363513", "Coca-Cola", null, 1L, 2L, 3L, null, 1L, null);

        assertThat(resultado.configuracionTienda()).isNull();
        verify(productoTiendaService, never()).asignar(anyLong(), anyLong(), any(), any(), any(), anyBoolean(),
                anyBoolean());
    }

    @Test
    void crearConTiendaFueraDeAlcanceNoCreaElProducto() {
        doThrow(new AccessDeniedException("x")).when(autorizacionTiendaService).exigirAcceso(9L);

        assertThatThrownBy(() -> servicio.crear(
                "P1", "7501055363513", "Coca-Cola", null, 1L, 2L, 3L, null, 9L, BigDecimal.ONE))
                .isInstanceOf(AccessDeniedException.class);
        verify(productoService, never()).crear(any(), any(), any(), any(), any(), any(), any(), any(), any());
    }
}
