package com.ais.marketbackend.productos.infrastructure.externo;

import com.ais.marketbackend.productos.application.services.interfaces.AnalizadorFotoProducto;
import java.net.http.HttpClient;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.ObjectMapper;

/**
 * Identifica un producto desde la foto del empaque con ChatGPT (OpenAI
 * Responses API, {@code POST /v1/responses}) y salida estructurada estricta
 * ({@code text.format} json_schema, {@code strict: true}): categoría y unidad
 * vienen como {@code enum} con las listas propias, así que el modelo no puede
 * inventar una que no exista.
 *
 * <p>HTTP directo (sin SDK) para no sumar dependencias. La API key solo vive
 * en el servidor ({@code OPENAI_API_KEY}); sin ella la función queda apagada.
 * Se envía únicamente la foto del producto y los nombres de categorías y
 * unidades — ningún dato de clientes, ventas ni usuarios.
 */
@Component
public class OpenAiAnalizadorFotoProducto implements AnalizadorFotoProducto {

    private static final Logger log = LoggerFactory.getLogger(OpenAiAnalizadorFotoProducto.class);

    /** Valor del enum cuando ninguna opción propia aplica. */
    static final String NINGUNA = "NINGUNA";

    private static final String INSTRUCCIONES = """
            Identificas productos de una tienda de abarrotes en Guatemala a partir de la foto de su \
            empaque, para darlos de alta en un punto de venta. Responde solo con lo que se ve o se \
            deduce con seguridad de la foto; si algo no se puede leer, deja ese campo vacío ("") en \
            lugar de adivinar.
            - nombre: nombre comercial del producto con su variante o sabor, en español, sin la \
            presentación (ej. "Gallina Picante", "Champú anticaspa anti comezón").
            - marca: la marca comercial impresa en el empaque (ej. "Head & Shoulders"), no el \
            nombre de la empresa fabricante.
            - presentacion: contenido neto tal como aparece (ej. "70g", "650 ml"), o "".
            - categoria: la opción de la lista que mejor corresponda, o "NINGUNA". Prefiere \
            siempre una de la lista si encaja razonablemente.
            - categoriaNueva: solo si categoria es "NINGUNA", el nombre de una categoría GENERAL \
            de abarrotes en español, en singular o plural natural y con mayúscula inicial \
            (ej. "Cuidado personal", "Bebidas", "Snacks"), nunca el producto mismo ni la marca \
            (no "Champú anticaspa" ni "Head & Shoulders"). Si categoria no es "NINGUNA", "".
            - unidad: la unidad de venta de la lista; un producto empacado se vende normalmente \
            por unidad. Si ninguna aplica, "NINGUNA".""";

    private final RestClient restClient;
    private final ObjectMapper objectMapper;
    private final String apiKey;
    private final String modelo;

    public OpenAiAnalizadorFotoProducto(
            ObjectMapper objectMapper,
            @Value("${app.ia.openai.api-key:}") String apiKey,
            @Value("${app.ia.openai.model:gpt-6.2-astra}") String modelo,
            @Value("${app.ia.openai.base-url:https://api.openai.com}") String baseUrl,
            @Value("${app.ia.openai.timeout:PT45S}") Duration timeout) {
        this.objectMapper = objectMapper;
        this.apiKey = apiKey == null ? "" : apiKey.trim();
        this.modelo = modelo;
        HttpClient httpClient = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build();
        JdkClientHttpRequestFactory requestFactory = new JdkClientHttpRequestFactory(httpClient);
        requestFactory.setReadTimeout(timeout);
        this.restClient = RestClient.builder().baseUrl(baseUrl).requestFactory(requestFactory).build();
    }

    @Override
    public boolean disponible() {
        return !apiKey.isEmpty();
    }

    @Override
    public Optional<ProductoIdentificado> analizar(
            byte[] imagen, String mediaType, List<String> categorias, List<String> unidades) {
        if (!disponible() || imagen == null || imagen.length == 0) {
            return Optional.empty();
        }
        try {
            Map<?, ?> respuesta = restClient.post()
                    .uri("/v1/responses")
                    .header("Authorization", "Bearer " + apiKey)
                    .header("Content-Type", "application/json")
                    .body(cuerpo(imagen, mediaType, categorias, unidades))
                    .retrieve()
                    .body(Map.class);
            return extraerTexto(respuesta).flatMap(this::parsear);
        } catch (RuntimeException e) {
            // Nunca loguear la key ni la imagen — solo el tipo de fallo.
            log.warn("ChatGPT no pudo analizar la foto: {} — {}", e.getClass().getSimpleName(), e.getMessage());
            return Optional.empty();
        }
    }

    Map<String, Object> cuerpo(byte[] imagen, String mediaType, List<String> categorias, List<String> unidades) {
        String dataUrl = "data:" + mediaType + ";base64," + Base64.getEncoder().encodeToString(imagen);
        Map<String, Object> esquema = Map.of(
                "type", "object",
                "properties", Map.of(
                        "nombre", Map.of("type", "string"),
                        "marca", Map.of("type", "string"),
                        "presentacion", Map.of("type", "string"),
                        "categoria", Map.of("type", "string", "enum", conNinguna(categorias)),
                        "categoriaNueva", Map.of("type", "string"),
                        "unidad", Map.of("type", "string", "enum", conNinguna(unidades))),
                // strict: true exige que TODAS las propiedades estén en required.
                "required", List.of("nombre", "marca", "presentacion", "categoria", "categoriaNueva", "unidad"),
                "additionalProperties", false);
        Map<String, Object> cuerpo = new LinkedHashMap<>();
        cuerpo.put("model", modelo);
        cuerpo.put("input", List.of(
                Map.of("role", "system", "content", INSTRUCCIONES),
                Map.of("role", "user", "content", List.of(
                        Map.of("type", "input_text", "text", "Identifica este producto."),
                        Map.of("type", "input_image", "image_url", dataUrl, "detail", "high")))));
        cuerpo.put("text", Map.of("format", Map.of(
                "type", "json_schema", "name", "producto", "strict", true, "schema", esquema)));
        return cuerpo;
    }

    private static List<String> conNinguna(List<String> opciones) {
        List<String> lista = new ArrayList<>(opciones.stream().distinct().toList());
        lista.add(NINGUNA);
        return lista;
    }

    /**
     * Texto de salida de la Responses API: {@code output[]} → item
     * {@code type=message} → {@code content[]} → parte {@code type=output_text}.
     * Una negativa ({@code type=refusal}) o un {@code status} distinto de
     * {@code completed} (p. ej. cortado por tokens) cuentan como "sin resultado".
     */
    static Optional<String> extraerTexto(Map<?, ?> respuesta) {
        if (respuesta == null || !"completed".equals(respuesta.get("status"))) {
            return Optional.empty();
        }
        if (!(respuesta.get("output") instanceof List<?> salida)) {
            return Optional.empty();
        }
        for (Object item : salida) {
            if (item instanceof Map<?, ?> mensaje && "message".equals(mensaje.get("type"))
                    && mensaje.get("content") instanceof List<?> partes) {
                for (Object parte : partes) {
                    if (parte instanceof Map<?, ?> p && "output_text".equals(p.get("type"))
                            && p.get("text") instanceof String texto) {
                        return Optional.of(texto);
                    }
                }
            }
        }
        return Optional.empty();
    }

    Optional<ProductoIdentificado> parsear(String json) {
        Map<?, ?> datos = objectMapper.readValue(json, Map.class);
        String categoria = opcion(datos, "categoria");
        return Optional.of(new ProductoIdentificado(
                texto(datos, "nombre"), texto(datos, "marca"), texto(datos, "presentacion"),
                categoria,
                // Si eligió una de la lista, una propuesta nueva sobra (y confundiría).
                categoria == null ? texto(datos, "categoriaNueva") : null,
                opcion(datos, "unidad")));
    }

    private static String texto(Map<?, ?> datos, String clave) {
        Object valor = datos.get(clave);
        if (valor == null) {
            return null;
        }
        String limpio = valor.toString().trim();
        return limpio.isEmpty() ? null : limpio;
    }

    private static String opcion(Map<?, ?> datos, String clave) {
        String valor = texto(datos, clave);
        return valor == null || NINGUNA.equals(valor) ? null : valor;
    }
}
