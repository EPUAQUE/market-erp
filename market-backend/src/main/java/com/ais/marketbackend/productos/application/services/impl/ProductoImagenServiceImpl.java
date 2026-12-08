package com.ais.marketbackend.productos.application.services.impl;

import com.ais.marketbackend.productos.application.dtos.ImagenProducto;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoImagenService;
import com.ais.marketbackend.productos.domain.exception.ImagenInvalidaException;
import com.ais.marketbackend.productos.domain.model.Producto;
import com.ais.marketbackend.productos.domain.model.ProductoImagen;
import com.ais.marketbackend.productos.domain.repository.ProductoImagenRepository;
import com.ais.marketbackend.productos.domain.repository.ProductoRepository;
import com.ais.marketbackend.shared.exceptions.ResourceNotFoundException;
import java.util.ArrayList;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ProductoImagenServiceImpl implements ProductoImagenService {

    private final ProductoRepository productoRepository;
    private final ProductoImagenRepository imagenRepository;

    public ProductoImagenServiceImpl(
            ProductoRepository productoRepository, ProductoImagenRepository imagenRepository) {
        this.productoRepository = productoRepository;
        this.imagenRepository = imagenRepository;
    }

    @Override
    @Transactional(readOnly = true)
    public List<ImagenProducto> listar(Long productoId) {
        return galeria(producto(productoId));
    }

    @Override
    @Transactional(readOnly = true)
    public void validarCupo(Long productoId) {
        if (galeria(producto(productoId)).size() >= MAX_IMAGENES) {
            throw new ImagenInvalidaException("El producto ya tiene " + MAX_IMAGENES + " fotos — quita una antes de agregar otra.");
        }
    }

    @Override
    @Transactional
    public List<ImagenProducto> agregar(Long productoId, String url) {
        // Con bloqueo: dos subidas simultáneas leerían el mismo conteo y ambas
        // pasarían el límite de MAX_IMAGENES.
        Producto producto = productoRepository.findByIdConBloqueo(productoId)
                .orElseThrow(() -> new ResourceNotFoundException("Producto no encontrado: " + productoId));
        if (producto.getImagenUrl() == null) {
            producto.actualizarImagen(url);
            return galeria(productoRepository.save(producto));
        }
        List<ProductoImagen> adicionales = imagenRepository.findByProductoId(productoId);
        if (adicionales.size() + 1 >= MAX_IMAGENES) {
            throw new ImagenInvalidaException("El producto ya tiene " + MAX_IMAGENES + " fotos — quita una antes de agregar otra.");
        }
        int siguienteOrden = adicionales.stream().mapToInt(ProductoImagen::orden).max().orElse(-1) + 1;
        imagenRepository.save(new ProductoImagen(null, productoId, url, siguienteOrden));
        return galeria(producto);
    }

    @Override
    @Transactional
    public Resultado eliminar(Long productoId, Long imagenId) {
        Producto producto = producto(productoId);
        ProductoImagen imagen = adicional(productoId, imagenId);
        imagenRepository.deleteById(imagen.id());
        return new Resultado(galeria(producto), imagen.url());
    }

    @Override
    @Transactional
    public Resultado eliminarPrincipal(Long productoId) {
        Producto producto = producto(productoId);
        String anterior = producto.getImagenUrl();
        if (anterior == null) {
            return new Resultado(galeria(producto), null);
        }
        List<ProductoImagen> adicionales = imagenRepository.findByProductoId(productoId);
        if (adicionales.isEmpty()) {
            producto.actualizarImagen(null);
        } else {
            ProductoImagen siguiente = adicionales.getFirst();
            producto.actualizarImagen(siguiente.url());
            imagenRepository.deleteById(siguiente.id());
        }
        return new Resultado(galeria(productoRepository.save(producto)), anterior);
    }

    @Override
    @Transactional
    public List<ImagenProducto> hacerPrincipal(Long productoId, Long imagenId) {
        Producto producto = producto(productoId);
        ProductoImagen imagen = adicional(productoId, imagenId);
        String principalAnterior = producto.getImagenUrl();
        if (principalAnterior == null) {
            imagenRepository.deleteById(imagen.id());
        } else {
            // La principal anterior toma el lugar de la elegida en la galería.
            imagenRepository.save(imagen.conUrl(principalAnterior));
        }
        producto.actualizarImagen(imagen.url());
        return galeria(productoRepository.save(producto));
    }

    private List<ImagenProducto> galeria(Producto producto) {
        List<ImagenProducto> imagenes = new ArrayList<>();
        if (producto.getImagenUrl() != null) {
            imagenes.add(new ImagenProducto(null, producto.getImagenUrl(), true));
        }
        for (ProductoImagen adicional : imagenRepository.findByProductoId(producto.getId())) {
            imagenes.add(new ImagenProducto(adicional.id(), adicional.url(), false));
        }
        return imagenes;
    }

    private Producto producto(Long productoId) {
        return productoRepository.findById(productoId)
                .orElseThrow(() -> new ResourceNotFoundException("Producto no encontrado: " + productoId));
    }

    /** La adicional debe ser de ESTE producto — un id de otro producto es "no encontrada". */
    private ProductoImagen adicional(Long productoId, Long imagenId) {
        return imagenRepository.findById(imagenId)
                .filter(i -> i.productoId().equals(productoId))
                .orElseThrow(() -> new ResourceNotFoundException("Foto no encontrada: " + imagenId));
    }
}
