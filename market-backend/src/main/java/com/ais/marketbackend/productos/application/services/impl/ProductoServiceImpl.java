package com.ais.marketbackend.productos.application.services.impl;

import com.ais.marketbackend.productos.application.dtos.ProductoResumen;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoService;
import com.ais.marketbackend.productos.domain.exception.ProductoDuplicadoException;
import com.ais.marketbackend.productos.domain.model.CodigoBarrasInterno;
import com.ais.marketbackend.productos.domain.model.Producto;
import com.ais.marketbackend.productos.domain.repository.ProductoRepository;
import com.ais.marketbackend.shared.domain.Pagina;
import com.ais.marketbackend.shared.exceptions.ResourceNotFoundException;
import com.ais.marketbackend.unidadesmedida.application.dtos.UnidadMedidaResumen;
import com.ais.marketbackend.unidadesmedida.application.services.interfaces.UnidadMedidaService;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ProductoServiceImpl implements ProductoService {

    private final ProductoRepository productoRepository;
    private final UnidadMedidaService unidadMedidaService;

    public ProductoServiceImpl(ProductoRepository productoRepository, UnidadMedidaService unidadMedidaService) {
        this.productoRepository = productoRepository;
        this.unidadMedidaService = unidadMedidaService;
    }

    @Override
    public ProductoResumen obtener(Long id) {
        return toResumen(obtenerORequerido(id));
    }

    @Override
    public Optional<ProductoResumen> buscarPorCodigoBarras(String codigoBarras) {
        if (codigoBarras == null || codigoBarras.isBlank()) {
            return Optional.empty();
        }
        return productoRepository.findByCodigoBarras(codigoBarras.trim()).map(this::toResumen);
    }

    /**
     * No reserva el código: dos dispositivos pidiendo a la vez pueden recibir
     * el mismo, y el segundo en crear recibe 409 (código de barras duplicado,
     * ver {@link #crear}) — basta con pedir otro. Aceptable para la frecuencia
     * real de altas manuales; evita una tabla de secuencia aparte.
     */
    @Override
    public String siguienteCodigoBarrasInterno() {
        return CodigoBarrasInterno.siguiente(productoRepository.findMaxCodigoBarrasInterno());
    }

    @Override
    @Transactional
    public ProductoResumen crear(
            String codigoInterno, String codigoBarras, String nombre, String descripcion, String descripcionCorta,
            Long categoriaId, Long marcaId, Long unidadMedidaId, String imagenUrl) {
        if (productoRepository.existsByCodigoInterno(codigoInterno)) {
            throw new ProductoDuplicadoException(codigoInterno);
        }
        // `codigo_barras` es UNIQUE en BD: sin este chequeo previo el
        // DataIntegrityViolationException lo traducía el adapter como "la
        // categoría, marca o unidad de medida no existe" — mensaje engañoso.
        if (codigoBarras != null && !codigoBarras.isBlank()
                && productoRepository.existsByCodigoBarras(codigoBarras.trim())) {
            throw ProductoDuplicadoException.porCodigoBarras(codigoBarras.trim());
        }
        Producto producto = Producto.nuevo(
                codigoInterno, codigoBarras, nombre, descripcion, descripcionCorta, categoriaId, marcaId,
                unidadMedidaId, imagenUrl);
        return toResumen(productoRepository.save(producto));
    }

    @Override
    @Transactional
    public ProductoResumen actualizar(
            Long id, String codigoBarras, String nombre, String descripcion, String descripcionCorta,
            Long categoriaId, Long marcaId, Long unidadMedidaId, String imagenUrl) {
        Producto producto = obtenerORequerido(id);
        producto.actualizarDatos(
                codigoBarras, nombre, descripcion, descripcionCorta, categoriaId, marcaId, unidadMedidaId, imagenUrl);
        return toResumen(productoRepository.save(producto));
    }

    @Override
    @Transactional
    public ProductoResumen actualizarImagen(Long id, String imagenUrl) {
        Producto producto = obtenerORequerido(id);
        producto.actualizarImagen(imagenUrl);
        return toResumen(productoRepository.save(producto));
    }

    @Override
    @Transactional
    public void activar(Long id) {
        Producto producto = obtenerORequerido(id);
        producto.activar();
        productoRepository.save(producto);
    }

    @Override
    @Transactional
    public void desactivar(Long id) {
        Producto producto = obtenerORequerido(id);
        producto.desactivar();
        productoRepository.save(producto);
    }

    @Override
    public List<ProductoResumen> listar() {
        Map<Long, UnidadMedidaResumen> unidades = unidadesPorId();
        return productoRepository.findAll().stream().map(p -> toResumen(p, unidades)).toList();
    }

    @Override
    public Pagina<ProductoResumen> listar(int pagina, int tamano) {
        Map<Long, UnidadMedidaResumen> unidades = unidadesPorId();
        return productoRepository.findAll(pagina, tamano).map(p -> toResumen(p, unidades));
    }

    private Producto obtenerORequerido(Long id) {
        return productoRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Producto no encontrado: " + id));
    }

    /** El catálogo de unidades es chico: una sola consulta por listado, no una por producto. */
    private Map<Long, UnidadMedidaResumen> unidadesPorId() {
        return unidadMedidaService.listar().stream()
                .collect(Collectors.toMap(UnidadMedidaResumen::id, Function.identity()));
    }

    private ProductoResumen toResumen(Producto producto) {
        return toResumen(producto, unidadesPorId());
    }

    private ProductoResumen toResumen(Producto producto, Map<Long, UnidadMedidaResumen> unidades) {
        UnidadMedidaResumen unidad = unidades.get(producto.getUnidadMedidaId());
        return new ProductoResumen(
                producto.getId(), producto.getCodigoInterno(), producto.getCodigoBarras(), producto.getNombre(),
                producto.getDescripcion(), producto.getDescripcionCorta(), producto.getCategoriaId(),
                producto.getMarcaId(), producto.getUnidadMedidaId(), producto.getImagenUrl(), producto.isActivo(),
                unidad != null ? unidad.abreviacion() : null, unidad != null && unidad.permiteFraccion());
    }
}
