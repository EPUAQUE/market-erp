package com.ais.marketbackend.productos.application.services;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.ais.marketbackend.categorias.application.dtos.CategoriaResumen;
import com.ais.marketbackend.categorias.application.services.interfaces.CategoriaService;
import com.ais.marketbackend.categorias.domain.model.EstadoCategoria;
import com.ais.marketbackend.marcas.application.dtos.MarcaResumen;
import com.ais.marketbackend.marcas.application.services.interfaces.MarcaService;
import com.ais.marketbackend.marcas.domain.model.EstadoMarca;
import com.ais.marketbackend.productos.application.dtos.AnalisisFotoProducto;
import com.ais.marketbackend.productos.application.services.impl.ProductoAnalisisFotoServiceImpl;
import com.ais.marketbackend.productos.application.services.interfaces.AnalizadorFotoProducto;
import com.ais.marketbackend.productos.application.services.interfaces.AnalizadorFotoProducto.ProductoIdentificado;
import com.ais.marketbackend.productos.domain.exception.AnalisisFotoException;
import com.ais.marketbackend.unidadesmedida.application.dtos.UnidadMedidaResumen;
import com.ais.marketbackend.unidadesmedida.application.services.interfaces.UnidadMedidaService;
import com.ais.marketbackend.unidadesmedida.domain.model.EstadoUnidadMedida;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class ProductoAnalisisFotoServiceImplTest {

    private static final byte[] FOTO = {1, 2, 3};

    private AnalizadorFotoProducto analizador;
    private ProductoAnalisisFotoServiceImpl servicio;

    @BeforeEach
    void setUp() {
        analizador = mock(AnalizadorFotoProducto.class);
        CategoriaService categorias = mock(CategoriaService.class);
        MarcaService marcas = mock(MarcaService.class);
        UnidadMedidaService unidades = mock(UnidadMedidaService.class);
        when(categorias.listar()).thenReturn(List.of(
                new CategoriaResumen(1L, "Snacks", null, EstadoCategoria.ACTIVA),
                new CategoriaResumen(2L, "Cuidado personal", null, EstadoCategoria.ACTIVA),
                new CategoriaResumen(3L, "Vieja", null, EstadoCategoria.INACTIVA)));
        when(marcas.listar()).thenReturn(List.of(
                new MarcaResumen(10L, "Head & Shoulders", EstadoMarca.ACTIVA),
                new MarcaResumen(11L, "Head", EstadoMarca.ACTIVA)));
        when(unidades.listar()).thenReturn(List.of(
                new UnidadMedidaResumen(20L, "Unidad", "und", EstadoUnidadMedida.ACTIVA)));
        servicio = new ProductoAnalisisFotoServiceImpl(analizador, categorias, marcas, unidades);
        when(analizador.disponible()).thenReturn(true);
    }

    @Test
    void resuelveNombresDeLaIaAIdsPropiosYSoloOfreceCategoriasActivas() {
        when(analizador.analizar(eq(FOTO), eq("image/jpeg"), eq(List.of("Snacks", "Cuidado personal")),
                eq(List.of("Unidad"))))
                .thenReturn(Optional.of(new ProductoIdentificado(
                        "Champú anti comezón", "HEAD & SHOULDERS", "650 ml", "Cuidado personal", null,
                        "Unidad")));

        AnalisisFotoProducto r = servicio.analizar(FOTO, "image/jpeg");

        assertThat(r.nombre()).isEqualTo("Champú anti comezón");
        assertThat(r.marcaId()).isEqualTo(10L); // exacta gana al prefijo "Head"
        assertThat(r.categoriaId()).isEqualTo(2L);
        assertThat(r.unidadMedidaId()).isEqualTo(20L);
        assertThat(r.presentacion()).isEqualTo("650 ml");
        assertThat(r.fuente()).isEqualTo("ChatGPT");
    }

    @Test
    void marcaQueNoExisteSeDevuelveComoTextoSinId() {
        when(analizador.analizar(any(), anyString(), any(), any()))
                .thenReturn(Optional.of(new ProductoIdentificado("Galletas", "Marilan", null, null, null, null)));

        AnalisisFotoProducto r = servicio.analizar(FOTO, "image/png");

        assertThat(r.marca()).isEqualTo("Marilan");
        assertThat(r.marcaId()).isNull();
        assertThat(r.categoriaId()).isNull();
        assertThat(r.categoriaNueva()).isNull();
    }

    @Test
    void categoriaNuevaQueNoExisteSeDevuelveParaCrearla() {
        when(analizador.analizar(any(), anyString(), any(), any()))
                .thenReturn(Optional.of(new ProductoIdentificado(
                        "Jugo de naranja", "Del Valle", "1 L", null, "Bebidas", "Unidad")));

        AnalisisFotoProducto r = servicio.analizar(FOTO, "image/jpeg");

        assertThat(r.categoriaId()).isNull();
        assertThat(r.categoriaNueva()).isEqualTo("Bebidas");
    }

    @Test
    void categoriaNuevaIgualAUnaActivaUsaLaExistente() {
        when(analizador.analizar(any(), anyString(), any(), any()))
                .thenReturn(Optional.of(new ProductoIdentificado(
                        "Papalinas", null, null, null, "SNACKS", null)));

        AnalisisFotoProducto r = servicio.analizar(FOTO, "image/jpeg");

        assertThat(r.categoriaId()).isEqualTo(1L);
        assertThat(r.categoriaNueva()).isNull();
    }

    @Test
    void categoriaNuevaIgualAUnaInactivaNoSeUsaNiSePropone() {
        when(analizador.analizar(any(), anyString(), any(), any()))
                .thenReturn(Optional.of(new ProductoIdentificado(
                        "Algo", null, null, null, "vieja", null)));

        AnalisisFotoProducto r = servicio.analizar(FOTO, "image/jpeg");

        assertThat(r.categoriaId()).isNull();
        assertThat(r.categoriaNueva()).isNull();
    }

    @Test
    void sinConfigurarONoValidaNoLlamaALaIa() {
        when(analizador.disponible()).thenReturn(false);
        assertThatThrownBy(() -> servicio.analizar(FOTO, "image/jpeg"))
                .isInstanceOf(AnalisisFotoException.class).hasMessageContaining("no está configurado");

        when(analizador.disponible()).thenReturn(true);
        assertThatThrownBy(() -> servicio.analizar(FOTO, "application/pdf"))
                .isInstanceOf(AnalisisFotoException.class).hasMessageContaining("Formato");
        assertThatThrownBy(() -> servicio.analizar(new byte[3 * 1024 * 1024], "image/jpeg"))
                .isInstanceOf(AnalisisFotoException.class).hasMessageContaining("2 MB");
        verify(analizador, never()).analizar(any(), anyString(), any(), any());
    }

    @Test
    void sinResultadoDeLaIaLanzaSinResultado() {
        when(analizador.analizar(any(), anyString(), any(), any())).thenReturn(Optional.empty());
        assertThatThrownBy(() -> servicio.analizar(FOTO, "image/jpeg"))
                .isInstanceOf(AnalisisFotoException.class).hasMessageContaining("No se pudo identificar");

        when(analizador.analizar(any(), anyString(), any(), any()))
                .thenReturn(Optional.of(new ProductoIdentificado(null, null, null, null, null, null)));
        assertThatThrownBy(() -> servicio.analizar(FOTO, "image/jpeg"))
                .isInstanceOf(AnalisisFotoException.class);
    }
}
