package com.ais.marketbackend.productos.application.services;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.ais.marketbackend.productos.application.services.impl.CantidadProductoServiceImpl;
import com.ais.marketbackend.productos.domain.exception.CantidadFraccionariaNoPermitidaException;
import com.ais.marketbackend.productos.domain.model.Producto;
import com.ais.marketbackend.productos.domain.repository.ProductoRepository;
import com.ais.marketbackend.unidadesmedida.application.dtos.UnidadMedidaResumen;
import com.ais.marketbackend.unidadesmedida.application.services.interfaces.UnidadMedidaService;
import com.ais.marketbackend.unidadesmedida.domain.model.EstadoUnidadMedida;
import java.math.BigDecimal;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class CantidadProductoServiceImplTest {

    private static final Long UNIDAD_ENTERA = 10L;
    private static final Long LIBRA = 11L;

    private ProductoRepository productoRepository;
    private UnidadMedidaService unidadMedidaService;
    private CantidadProductoServiceImpl servicio;

    @BeforeEach
    void setUp() {
        productoRepository = mock(ProductoRepository.class);
        unidadMedidaService = mock(UnidadMedidaService.class);
        servicio = new CantidadProductoServiceImpl(productoRepository, unidadMedidaService);
        when(unidadMedidaService.obtener(UNIDAD_ENTERA))
                .thenReturn(new UnidadMedidaResumen(UNIDAD_ENTERA, "Unidad", "u", EstadoUnidadMedida.ACTIVA, false));
        when(unidadMedidaService.obtener(LIBRA))
                .thenReturn(new UnidadMedidaResumen(LIBRA, "Libra", "lb", EstadoUnidadMedida.ACTIVA, true));
    }

    private void producto(Long id, String nombre, Long unidadMedidaId) {
        Producto producto = mock(Producto.class);
        when(producto.getNombre()).thenReturn(nombre);
        when(producto.getUnidadMedidaId()).thenReturn(unidadMedidaId);
        when(productoRepository.findById(id)).thenReturn(Optional.of(producto));
    }

    @Test
    void productoPorLibraAceptaFraccion() {
        producto(1L, "Tomate", LIBRA);

        assertThatCode(() -> servicio.validarCantidad(1L, new BigDecimal("0.25"))).doesNotThrowAnyException();
    }

    @Test
    void productoPorUnidadRechazaFraccion() {
        producto(2L, "Gaseosa 600 ml", UNIDAD_ENTERA);

        assertThatThrownBy(() -> servicio.validarCantidad(2L, new BigDecimal("1.5")))
                .isInstanceOf(CantidadFraccionariaNoPermitidaException.class)
                .hasMessageContaining("Gaseosa 600 ml");
    }

    @Test
    void cantidadEnteraNoConsultaElProducto() {
        servicio.validarCantidad(2L, new BigDecimal("3.0000"));

        verify(productoRepository, never()).findById(any());
    }

    @Test
    void productoInexistenteSeDejaAlFlujoQueCreaLaLinea() {
        when(productoRepository.findById(99L)).thenReturn(Optional.empty());

        assertThatCode(() -> servicio.validarCantidad(99L, new BigDecimal("0.5"))).doesNotThrowAnyException();
    }
}
