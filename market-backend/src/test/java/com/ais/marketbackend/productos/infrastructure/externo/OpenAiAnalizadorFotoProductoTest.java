package com.ais.marketbackend.productos.infrastructure.externo;

import static org.assertj.core.api.Assertions.assertThat;

import com.ais.marketbackend.productos.application.services.interfaces.AnalizadorFotoProducto.ProductoIdentificado;
import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.ObjectMapper;
import tools.jackson.databind.json.JsonMapper;

class OpenAiAnalizadorFotoProductoTest {

    private static final ObjectMapper JSON = JsonMapper.builder().build();

    private static String respuestaCompletada(String jsonProducto) {
        return JSON.writeValueAsString(Map.of(
                "status", "completed",
                "output", List.of(Map.of(
                        "type", "message",
                        "content", List.of(Map.of("type", "output_text", "text", jsonProducto))))));
    }

    @Test
    void sinApiKeyNoEstaDisponibleNiLlamaANada() {
        OpenAiAnalizadorFotoProducto ia = new OpenAiAnalizadorFotoProducto(
                JSON, "  ", "modelo", "http://127.0.0.1:1", Duration.ofSeconds(1));

        assertThat(ia.disponible()).isFalse();
        assertThat(ia.analizar(new byte[] {1}, "image/jpeg", List.of(), List.of())).isEmpty();
    }

    @Test
    void enviaFotoYEsquemaEstrictoConLasListasPropiasYParseaLaRespuesta() throws Exception {
        HttpServer servidor = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        AtomicReference<String> cuerpoRecibido = new AtomicReference<>();
        AtomicReference<String> autorizacion = new AtomicReference<>();
        servidor.createContext("/v1/responses", intercambio -> {
            autorizacion.set(intercambio.getRequestHeaders().getFirst("Authorization"));
            cuerpoRecibido.set(new String(intercambio.getRequestBody().readAllBytes(), StandardCharsets.UTF_8));
            byte[] cuerpo = respuestaCompletada("""
                    {"nombre":"Champú anticaspa anti comezón","marca":"Head & Shoulders",
                     "presentacion":"650 ml","categoria":"Cuidado personal",
                     "categoriaNueva":"Higiene","unidad":"NINGUNA"}
                    """).getBytes(StandardCharsets.UTF_8);
            intercambio.getResponseHeaders().add("Content-Type", "application/json");
            intercambio.sendResponseHeaders(200, cuerpo.length);
            intercambio.getResponseBody().write(cuerpo);
            intercambio.close();
        });
        servidor.start();
        try {
            OpenAiAnalizadorFotoProducto ia = new OpenAiAnalizadorFotoProducto(
                    JSON, "sk-test", "gpt-prueba",
                    "http://127.0.0.1:" + servidor.getAddress().getPort(), Duration.ofSeconds(5));

            Optional<ProductoIdentificado> r = ia.analizar(
                    new byte[] {1, 2, 3}, "image/jpeg", List.of("Snacks", "Cuidado personal"), List.of("Unidad"));

            assertThat(autorizacion.get()).isEqualTo("Bearer sk-test");
            Map<?, ?> enviado = JSON.readValue(cuerpoRecibido.get(), Map.class);
            assertThat(enviado.get("model")).isEqualTo("gpt-prueba");
            String crudo = cuerpoRecibido.get();
            assertThat(crudo).contains("\"type\":\"json_schema\"").contains("\"strict\":true")
                    .contains("\"input_image\"").contains("data:image/jpeg;base64,AQID")
                    .contains("[\"Snacks\",\"Cuidado personal\",\"NINGUNA\"]")
                    .contains("[\"Unidad\",\"NINGUNA\"]")
                    .contains("\"categoriaNueva\"");

            assertThat(r).isPresent();
            assertThat(r.get().nombre()).isEqualTo("Champú anticaspa anti comezón");
            assertThat(r.get().marca()).isEqualTo("Head & Shoulders");
            assertThat(r.get().presentacion()).isEqualTo("650 ml");
            assertThat(r.get().categoria()).isEqualTo("Cuidado personal");
            assertThat(r.get().unidad()).isNull(); // NINGUNA → null
            // Eligió una de la lista: la propuesta nueva se descarta.
            assertThat(r.get().categoriaNueva()).isNull();
        } finally {
            servidor.stop(0);
        }
    }

    @Test
    void categoriaNingunaConservaLaPropuestaNueva() {
        OpenAiAnalizadorFotoProducto ia = new OpenAiAnalizadorFotoProducto(
                JSON, "sk-test", "m", "http://127.0.0.1:1", Duration.ofMillis(300));

        Optional<ProductoIdentificado> r = ia.parsear("""
                {"nombre":"Champú","marca":"Head & Shoulders","presentacion":"",
                 "categoria":"NINGUNA","categoriaNueva":" Cuidado personal ","unidad":"Unidad"}
                """);

        assertThat(r).isPresent();
        assertThat(r.get().categoria()).isNull();
        assertThat(r.get().categoriaNueva()).isEqualTo("Cuidado personal");
        assertThat(r.get().presentacion()).isNull();
    }

    @Test
    void negativaOIncompletoNoDanResultado() {
        assertThat(OpenAiAnalizadorFotoProducto.extraerTexto(Map.of(
                "status", "completed",
                "output", List.of(Map.of("type", "message",
                        "content", List.of(Map.of("type", "refusal", "refusal", "no")))))))
                .isEmpty();
        assertThat(OpenAiAnalizadorFotoProducto.extraerTexto(Map.of("status", "incomplete", "output", List.of())))
                .isEmpty();
        assertThat(OpenAiAnalizadorFotoProducto.extraerTexto(null)).isEmpty();
    }

    @Test
    void servicioCaidoDegradaAVacio() {
        OpenAiAnalizadorFotoProducto ia = new OpenAiAnalizadorFotoProducto(
                JSON, "sk-test", "m", "http://127.0.0.1:1", Duration.ofMillis(300));

        assertThat(ia.analizar(new byte[] {1}, "image/jpeg", List.of("A"), List.of("B"))).isEmpty();
    }
}
