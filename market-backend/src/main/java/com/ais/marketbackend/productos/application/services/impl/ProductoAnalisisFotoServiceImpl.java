package com.ais.marketbackend.productos.application.services.impl;

import com.ais.marketbackend.categorias.application.dtos.CategoriaResumen;
import com.ais.marketbackend.categorias.application.services.interfaces.CategoriaService;
import com.ais.marketbackend.marcas.application.dtos.MarcaResumen;
import com.ais.marketbackend.marcas.application.services.interfaces.MarcaService;
import com.ais.marketbackend.productos.application.dtos.AnalisisFotoProducto;
import com.ais.marketbackend.productos.application.services.interfaces.AnalizadorFotoProducto;
import com.ais.marketbackend.productos.application.services.interfaces.AnalizadorFotoProducto.ProductoIdentificado;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoAnalisisFotoService;
import com.ais.marketbackend.productos.domain.exception.AnalisisFotoException;
import com.ais.marketbackend.unidadesmedida.application.dtos.UnidadMedidaResumen;
import com.ais.marketbackend.unidadesmedida.application.services.interfaces.UnidadMedidaService;
import java.text.Normalizer;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;

/**
 * Orquesta la IA de fotos: arma las listas activas propias, llama al
 * analizador y traduce nombres a ids. Sin {@code @Transactional}: la llamada a
 * la IA tarda segundos y no debe retener una conexión de BD.
 */
@Service
public class ProductoAnalisisFotoServiceImpl implements ProductoAnalisisFotoService {

    static final long MAX_BYTES = 2L * 1024 * 1024;
    private static final Set<String> TIPOS = Set.of("image/jpeg", "image/png", "image/webp");

    private final AnalizadorFotoProducto analizador;
    private final CategoriaService categoriaService;
    private final MarcaService marcaService;
    private final UnidadMedidaService unidadMedidaService;

    public ProductoAnalisisFotoServiceImpl(
            AnalizadorFotoProducto analizador, CategoriaService categoriaService, MarcaService marcaService,
            UnidadMedidaService unidadMedidaService) {
        this.analizador = analizador;
        this.categoriaService = categoriaService;
        this.marcaService = marcaService;
        this.unidadMedidaService = unidadMedidaService;
    }

    @Override
    public boolean disponible() {
        return analizador.disponible();
    }

    @Override
    public AnalisisFotoProducto analizar(byte[] imagen, String mediaType) {
        if (!analizador.disponible()) {
            throw AnalisisFotoException.noDisponible();
        }
        if (imagen == null || imagen.length == 0) {
            throw AnalisisFotoException.imagenInvalida("La foto está vacía.");
        }
        if (imagen.length > MAX_BYTES) {
            throw AnalisisFotoException.imagenInvalida("La foto supera 2 MB.");
        }
        if (mediaType == null || !TIPOS.contains(mediaType)) {
            throw AnalisisFotoException.imagenInvalida("Formato no permitido — use JPG, PNG o WEBP.");
        }
        // Estados por nombre: no se importa el enum de dominio de otro módulo.
        List<CategoriaResumen> todasLasCategorias = categoriaService.listar();
        List<CategoriaResumen> categorias = todasLasCategorias.stream()
                .filter(c -> "ACTIVA".equals(c.estado().name())).toList();
        List<UnidadMedidaResumen> unidades = unidadMedidaService.listar().stream()
                .filter(u -> "ACTIVA".equals(u.estado().name())).toList();

        ProductoIdentificado ia = analizador.analizar(
                        imagen, mediaType,
                        categorias.stream().map(CategoriaResumen::nombre).toList(),
                        unidades.stream().map(UnidadMedidaResumen::nombre).toList())
                .orElseThrow(AnalisisFotoException::sinResultado);
        if (ia.nombre() == null && ia.marca() == null) {
            throw AnalisisFotoException.sinResultado();
        }

        Map<String, Long> categoriaPorNombre = categorias.stream()
                .collect(Collectors.toMap(CategoriaResumen::nombre, CategoriaResumen::id,
                        (a, b) -> a));
        Map<String, Long> unidadPorNombre = unidades.stream()
                .collect(Collectors.toMap(UnidadMedidaResumen::nombre, UnidadMedidaResumen::id,
                        (a, b) -> a));
        List<MarcaResumen> marcas = marcaService.listar().stream()
                .filter(m -> "ACTIVA".equals(m.estado().name())).toList();

        Long categoriaId = ia.categoria() == null ? null : categoriaPorNombre.get(ia.categoria());
        String categoriaNueva = null;
        if (categoriaId == null && ia.categoriaNueva() != null) {
            CategoriaResumen existente = buscarCategoriaIgual(todasLasCategorias, ia.categoriaNueva());
            if (existente == null) {
                categoriaNueva = ia.categoriaNueva();
            } else if ("ACTIVA".equals(existente.estado().name())) {
                // La IA "propuso" una que ya existe con otra escritura.
                categoriaId = existente.id();
            }
            // Igual a una INACTIVA: ni se usa ni se propone (crearla daría
            // nombre duplicado) — el usuario elige a mano.
        }

        return new AnalisisFotoProducto(
                ia.nombre(), ia.marca(), buscarMarca(marcas, ia.marca()), ia.presentacion(),
                categoriaId, categoriaNueva,
                ia.unidad() == null ? null : unidadPorNombre.get(ia.unidad()),
                "ChatGPT");
    }

    /** Igualdad sin mayúsculas/acentos/espacios — sin prefijos: son nombres genéricos. */
    static CategoriaResumen buscarCategoriaIgual(List<CategoriaResumen> categorias, String nombre) {
        String buscada = normalizar(nombre);
        if (buscada.isEmpty()) {
            return null;
        }
        // Si hay una activa y una inactiva con el mismo nombre, gana la activa.
        return categorias.stream()
                .filter(c -> normalizar(c.nombre()).equals(buscada))
                .min((a, b) -> Boolean.compare(
                        !"ACTIVA".equals(a.estado().name()), !"ACTIVA".equals(b.estado().name())))
                .orElse(null);
    }

    /**
     * Misma regla que la app ({@code buscarOpcionPorNombre}): igualdad sin
     * mayúsculas/acentos/espacios/guiones, o la marca propia más larga que sea
     * prefijo de la leída ("Head & Shoulders Pro" → "Head & Shoulders").
     */
    static Long buscarMarca(List<MarcaResumen> marcas, String leida) {
        if (leida == null) {
            return null;
        }
        String buscada = normalizar(leida);
        if (buscada.isEmpty()) {
            return null;
        }
        MarcaResumen mejor = null;
        for (MarcaResumen m : marcas) {
            String propia = normalizar(m.nombre());
            if (propia.equals(buscada)) {
                return m.id();
            }
            if (propia.length() >= 4 && buscada.startsWith(propia)
                    && (mejor == null || propia.length() > normalizar(mejor.nombre()).length())) {
                mejor = m;
            }
        }
        return mejor == null ? null : mejor.id();
    }

    static String normalizar(String texto) {
        String sinAcentos = Normalizer.normalize(texto, Normalizer.Form.NFD).replaceAll("\\p{M}", "");
        return sinAcentos.toLowerCase(Locale.ROOT).replaceAll("[^a-z0-9]", "");
    }
}
