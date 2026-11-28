package com.ais.marketbackend.productos.domain.model;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.util.Optional;
import org.junit.jupiter.api.Test;

class CodigoBarrasInternoTest {

    @Test
    void primerCodigoCuandoNoHayNinguno() {
        assertThat(CodigoBarrasInterno.siguiente(Optional.empty())).isEqualTo("2000000000015");
    }

    @Test
    void siguienteIncrementaElConsecutivoYRecalculaElVerificador() {
        assertThat(CodigoBarrasInterno.siguiente(Optional.of("2000000000015"))).isEqualTo("2000000000022");
        assertThat(CodigoBarrasInterno.siguiente(Optional.of("2000000000091"))).isEqualTo("2000000000107");
    }

    @Test
    void digitoVerificadorCoincideConEan13Reales() {
        // Códigos EAN-13 reales (verificador conocido).
        assertThat(CodigoBarrasInterno.digitoVerificador("740635900098")).isEqualTo(3); // 7406359000983
        assertThat(CodigoBarrasInterno.digitoVerificador("544900000099")).isEqualTo(6); // 5449000000996
    }

    @Test
    void codigosGeneradosSonEan13Validos() {
        String codigo = CodigoBarrasInterno.siguiente(Optional.of("2000012345678"));
        assertThat(codigo).hasSize(13).startsWith("20");
        assertThat(CodigoBarrasInterno.digitoVerificador(codigo.substring(0, 12)))
                .isEqualTo(codigo.charAt(12) - '0');
    }

    @Test
    void esInternoSoloConPrefijo20Y13Digitos() {
        assertThat(CodigoBarrasInterno.esInterno("2000000000015")).isTrue();
        assertThat(CodigoBarrasInterno.esInterno("7406359000983")).isFalse();
        assertThat(CodigoBarrasInterno.esInterno("20000")).isFalse();
        assertThat(CodigoBarrasInterno.esInterno(null)).isFalse();
    }

    @Test
    void agotarElRangoFalla() {
        assertThatThrownBy(() -> CodigoBarrasInterno.siguiente(Optional.of("2099999999999")))
                .isInstanceOf(IllegalStateException.class);
    }
}
