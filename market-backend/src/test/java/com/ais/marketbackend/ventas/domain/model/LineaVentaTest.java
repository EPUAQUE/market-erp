package com.ais.marketbackend.ventas.domain.model;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class LineaVentaTest {

    @Test
    void subtotalMultiplicaCantidadPorPrecioUnitario() {
        LineaVenta linea = LineaVenta.nueva(1L, new BigDecimal("4"), new BigDecimal("2.50"));

        assertThat(linea.subtotal()).isEqualByComparingTo(new BigDecimal("10.00"));
    }

    @Test
    void cantidadCeroOMenorEsInvalida() {
        assertThatThrownBy(() -> LineaVenta.nueva(1L, BigDecimal.ZERO, BigDecimal.ONE))
                .isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void cantidadPorPesoConCuatroDecimalesEsValidaYElSubtotalSeRedondeaACentavos() {
        // 1 oz = 0.0625 lb; 0.3333 lb x Q7.25 = 2.416425, se cobra Q2.42.
        LineaVenta onza = LineaVenta.nueva(1L, new BigDecimal("0.0625"), new BigDecimal("8.00"));
        LineaVenta tercio = LineaVenta.nueva(1L, new BigDecimal("0.3333"), new BigDecimal("7.25"));

        assertThat(onza.subtotal()).isEqualByComparingTo("0.50");
        assertThat(tercio.subtotal()).isEqualTo(new BigDecimal("2.42"));
    }

    @Test
    void cantidadConMasDeCuatroDecimalesEsInvalida() {
        assertThatThrownBy(() -> LineaVenta.nueva(1L, new BigDecimal("2.12345"), BigDecimal.ONE))
                .isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void precioUnitarioNegativoEsInvalido() {
        assertThatThrownBy(() -> LineaVenta.nueva(1L, BigDecimal.ONE, new BigDecimal("-1")))
                .isInstanceOf(IllegalArgumentException.class);
    }
}
