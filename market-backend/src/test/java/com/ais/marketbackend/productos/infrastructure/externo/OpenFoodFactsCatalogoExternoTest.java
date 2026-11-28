package com.ais.marketbackend.productos.infrastructure.externo;

import static org.assertj.core.api.Assertions.assertThat;

import com.ais.marketbackend.productos.application.dtos.DatosProductoExterno;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.Test;

class OpenFoodFactsCatalogoExternoTest {

    /**
     * Simula la API real: un producto que no es alimento responde 302 hacia
     * la base hermana (Open Beauty Facts) — el adaptador debe pedir
     * product_type=all y seguir la redirección.
     */
    @Test
    void sigueLaRedireccionHaciaLaBaseHermanaParaProductosQueNoSonAlimento() throws Exception {
        HttpServer servidor = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        AtomicReference<String> consultaRecibida = new AtomicReference<>();
        String base = "http://127.0.0.1:" + servidor.getAddress().getPort();
        servidor.createContext("/api/v2/product/7500435231268.json", intercambio -> {
            consultaRecibida.set(intercambio.getRequestURI().getQuery());
            intercambio.getResponseHeaders().add("Location", base + "/beauty/7500435231268.json");
            intercambio.sendResponseHeaders(302, -1);
            intercambio.close();
        });
        servidor.createContext("/beauty/7500435231268.json", intercambio -> {
            byte[] cuerpo = """
                    {"status":1,"product":{"product_name":"Head & shoulders anti comezón 650ml",
                     "brands":"head","product_type":"beauty"}}
                    """.getBytes(StandardCharsets.UTF_8);
            intercambio.getResponseHeaders().add("Content-Type", "application/json");
            intercambio.sendResponseHeaders(200, cuerpo.length);
            intercambio.getResponseBody().write(cuerpo);
            intercambio.close();
        });
        servidor.start();
        try {
            OpenFoodFactsCatalogoExterno catalogo =
                    new OpenFoodFactsCatalogoExterno(base, true, Duration.ofSeconds(3));

            Optional<DatosProductoExterno> datos = catalogo.buscar("7500435231268");

            assertThat(consultaRecibida.get()).contains("product_type=all");
            assertThat(datos).isPresent();
            assertThat(datos.get().nombre()).isEqualTo("Head & shoulders anti comezón 650ml");
            assertThat(datos.get().fuente()).isEqualTo("Open Beauty Facts");
        } finally {
            servidor.stop(0);
        }
    }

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
