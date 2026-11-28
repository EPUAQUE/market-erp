package com.ais.marketbackend.productos.infrastructure.externo;

import com.ais.marketbackend.productos.application.dtos.DatosProductoExterno;
import com.ais.marketbackend.productos.application.services.interfaces.CatalogoExternoProductos;
import java.net.http.HttpClient;
import java.time.Duration;
import java.util.Map;
import java.util.Optional;
import java.util.regex.Pattern;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;

/**
 * Adaptador a Open Food Facts (base pública y gratuita, licencia ODbL). Buena
 * cobertura de marcas internacionales; los productos locales de Guatemala
 * muchas veces no aparecen — por eso todo fallo degrada a "sin sugerencia".
 *
 * <p>Consulta con {@code product_type=all}: un producto que no es alimento
 * (champú, jabón, detergente, comida de mascota) vive en una base hermana
 * (Open Beauty / Products / Pet Food Facts) y la API responde con un 302
 * hacia ella — por eso el cliente HTTP sigue redirecciones. Sin esto, todo
 * lo que no es comida salía como "no encontrado".
 *
 * <p>El User-Agent es genérico a propósito (Open Food Facts pide identificar
 * la app); no se envía ningún dato del cliente ni del usuario.
 */
@Component
public class OpenFoodFactsCatalogoExterno implements CatalogoExternoProductos {

    private static final Logger log = LoggerFactory.getLogger(OpenFoodFactsCatalogoExterno.class);

    /** EAN-8, UPC-A, EAN-13, GTIN-14. Cualquier otra cosa (códigos internos) ni se consulta. */
    private static final Pattern CODIGO_GTIN = Pattern.compile("\\d{8,14}");

    private static final String CAMPOS = "product_name,product_name_es,generic_name_es,brands,quantity,"
            + "image_front_url,image_url,product_type";

    private static final Map<String, String> FUENTE_POR_TIPO = Map.of(
            "food", "Open Food Facts",
            "beauty", "Open Beauty Facts",
            "product", "Open Products Facts",
            "petfood", "Open Pet Food Facts");

    private final RestClient restClient;
    private final boolean habilitado;

    public OpenFoodFactsCatalogoExterno(
            @Value("${app.catalogo-externo.open-food-facts.base-url:https://world.openfoodfacts.org}") String baseUrl,
            @Value("${app.catalogo-externo.open-food-facts.enabled:true}") boolean habilitado,
            @Value("${app.catalogo-externo.open-food-facts.timeout:PT4S}") Duration timeout) {
        this.habilitado = habilitado;
        // NORMAL: sigue los 302 hacia las bases hermanas (nunca de https a http).
        HttpClient httpClient = HttpClient.newBuilder()
                .connectTimeout(timeout)
                .followRedirects(HttpClient.Redirect.NORMAL)
                .build();
        JdkClientHttpRequestFactory requestFactory = new JdkClientHttpRequestFactory(httpClient);
        requestFactory.setReadTimeout(timeout);
        this.restClient = RestClient.builder()
                .baseUrl(baseUrl)
                .requestFactory(requestFactory)
                .defaultHeader("User-Agent", "MarketERP/1.0")
                .build();
    }

    @Override
    public Optional<DatosProductoExterno> buscar(String codigoBarras) {
        if (!habilitado || codigoBarras == null || !CODIGO_GTIN.matcher(codigoBarras).matches()) {
            return Optional.empty();
        }
        try {
            Map<?, ?> respuesta = restClient.get()
                    .uri(uri -> uri.path("/api/v2/product/{codigo}.json")
                            .queryParam("product_type", "all")
                            .queryParam("fields", CAMPOS)
                            .build(codigoBarras))
                    .retrieve()
                    .body(Map.class);
            return mapear(respuesta);
        } catch (HttpClientErrorException.NotFound e) {
            // Código no registrado en Open Food Facts — caso normal, no es un fallo.
            return Optional.empty();
        } catch (RuntimeException e) {
            // Timeout, DNS, red bloqueada, rate limit (429), 5xx… — WARN para que
            // se vea en los logs de producción (DEBUG no se imprime ahí).
            log.warn("Open Food Facts no respondió para {}: {} — {}", codigoBarras,
                    e.getClass().getSimpleName(), e.getMessage());
            return Optional.empty();
        }
    }

    static Optional<DatosProductoExterno> mapear(Map<?, ?> respuesta) {
        if (respuesta == null || !(respuesta.get("product") instanceof Map<?, ?> producto)) {
            return Optional.empty();
        }
        String nombre = primeroNoVacio(
                texto(producto, "product_name_es"), texto(producto, "product_name"), texto(producto, "generic_name_es"));
        String marca = primeraMarca(texto(producto, "brands"));
        String cantidad = texto(producto, "quantity");
        String imagenUrl = primeroNoVacio(texto(producto, "image_front_url"), texto(producto, "image_url"));
        if (nombre == null && marca == null) {
            return Optional.empty();
        }
        return Optional.of(new DatosProductoExterno(
                recortar(nombre, 150), recortar(marca, 100), recortar(cantidad, 50), recortarUrl(imagenUrl),
                fuente(texto(producto, "product_type"))));
    }

    /** Map.of no acepta claves null: sin product_type (respuestas viejas) se asume alimento. */
    private static String fuente(String tipoProducto) {
        return tipoProducto == null
                ? "Open Food Facts"
                : FUENTE_POR_TIPO.getOrDefault(tipoProducto, "Open Food Facts");
    }

    private static String texto(Map<?, ?> mapa, String clave) {
        Object valor = mapa.get(clave);
        if (valor == null) {
            return null;
        }
        String limpio = valor.toString().trim();
        return limpio.isEmpty() ? null : limpio;
    }

    private static String primeroNoVacio(String... valores) {
        for (String valor : valores) {
            if (valor != null) {
                return valor;
            }
        }
        return null;
    }

    /** "Coca-Cola, The Coca-Cola Company" → "Coca-Cola". */
    private static String primeraMarca(String marcas) {
        if (marcas == null) {
            return null;
        }
        String primera = marcas.split(",")[0].trim();
        return primera.isEmpty() ? null : primera;
    }

    private static String recortar(String valor, int max) {
        return valor == null || valor.length() <= max ? valor : valor.substring(0, max).trim();
    }

    /** imagenUrl del producto admite 500 caracteres — una URL más larga no se trunca, se descarta. */
    private static String recortarUrl(String url) {
        return url == null || url.length() > 500 || !url.startsWith("https://") ? null : url;
    }
}
