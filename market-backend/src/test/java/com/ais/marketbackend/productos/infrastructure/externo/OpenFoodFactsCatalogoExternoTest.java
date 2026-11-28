package com.ais.marketbackend.productos.infrastructure.externo;

import static org.assertj.core.api.Assertions.assertThat;

import com.ais.marketbackend.productos.application.dtos.DatosProductoExterno;
import java.time.Duration;
import java.util.Map;
import java.util.Optional;
import org.junit.jupiter.api.Test;

class OpenFoodFactsCatalogoExternoTest {

    @Test
    void mapearPrefiereNombreEnEspanolYTomaLaPrimeraMarca() {
        Map<String, Object> respuesta = Map.of("status", 1, "product", Map.of(
                "product_name", "Coca-Cola Original",
                "product_name_es", "Coca-Cola Sabor Original",
                "brands", "Coca-Cola, The Coca-Cola Company",
                "quantity", "600 ml",
                "image_front_url", "https://images.openfoodfacts.org/x.jpg"));

        Optional<DatosProductoExterno> datos = OpenFoodFactsCatalogoExterno.mapear(respuesta);

        assertThat(datos).isPresent();
        assertThat(datos.get().nombre()).isEqualTo("Coca-Cola Sabor Original");
        assertThat(datos.get().marca()).isEqualTo("Coca-Cola");
        assertThat(datos.get().cantidad()).isEqualTo("600 ml");
        assertThat(datos.get().imagenUrl()).isEqualTo("https://images.openfoodfacts.org/x.jpg");
    }

    @Test
    void mapearSinNombreNiMarcaNoSugiereNada() {
        assertThat(OpenFoodFactsCatalogoExterno.mapear(Map.of("product", Map.of("quantity", "1 kg")))).isEmpty();
        assertThat(OpenFoodFactsCatalogoExterno.mapear(Map.of("status", 0))).isEmpty();
        assertThat(OpenFoodFactsCatalogoExterno.mapear(null)).isEmpty();
    }

    @Test
    void mapearDescartaImagenesQueNoSonHttps() {
        Optional<DatosProductoExterno> datos = OpenFoodFactsCatalogoExterno.mapear(
                Map.of("product", Map.of("product_name", "Galletas", "image_url", "http://inseguro/x.jpg")));

        assertThat(datos).isPresent();
        assertThat(datos.get().imagenUrl()).isNull();
    }

    @Test
    void buscarNoConsultaCodigosQueNoSonGtin() {
        OpenFoodFactsCatalogoExterno catalogo =
                new OpenFoodFactsCatalogoExterno("http://127.0.0.1:1", true, Duration.ofMillis(200));

        assertThat(catalogo.buscar("P-001")).isEmpty();
        assertThat(catalogo.buscar("123")).isEmpty();
        assertThat(catalogo.buscar(null)).isEmpty();
    }

    @Test
    void buscarDeshabilitadoNoSugiereNada() {
        OpenFoodFactsCatalogoExterno catalogo =
                new OpenFoodFactsCatalogoExterno("http://127.0.0.1:1", false, Duration.ofMillis(200));

        assertThat(catalogo.buscar("7501055363513")).isEmpty();
    }

    @Test
    void buscarConServicioCaidoDegradaAVacio() {
        OpenFoodFactsCatalogoExterno catalogo =
                new OpenFoodFactsCatalogoExterno("http://127.0.0.1:1", true, Duration.ofMillis(200));

        assertThat(catalogo.buscar("7501055363513")).isEmpty();
    }
}
