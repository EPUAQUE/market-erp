package com.ais.marketbackend.productos.application.services;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.ais.marketbackend.productos.application.dtos.ImagenProducto;
import com.ais.marketbackend.productos.application.services.impl.ProductoImagenServiceImpl;
import com.ais.marketbackend.productos.application.services.interfaces.ProductoImagenService;
import com.ais.marketbackend.productos.domain.exception.ImagenInvalidaException;
import com.ais.marketbackend.productos.domain.model.Producto;
import com.ais.marketbackend.productos.domain.model.ProductoImagen;
import com.ais.marketbackend.productos.domain.repository.ProductoImagenRepository;
import com.ais.marketbackend.productos.domain.repository.ProductoRepository;
import com.ais.marketbackend.shared.domain.Pagina;
import com.ais.marketbackend.shared.exceptions.ResourceNotFoundException;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicLong;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

class ProductoImagenServiceImplTest {

    private FakeProductos productos;
    private FakeImagenes imagenes;
    private ProductoImagenServiceImpl servicio;

    @BeforeEach
    void setUp() {
        productos = new FakeProductos();
        imagenes = new FakeImagenes();
        servicio = new ProductoImagenServiceImpl(productos, imagenes);
    }

    @Test
    void laPrimeraFotoPasaASerLaPrincipalYLasDemasSeAgreganEnOrden() {
        long id = productos.crear(null);

        servicio.agregar(id, "/a.jpg");
        servicio.agregar(id, "/b.jpg");
        List<ImagenProducto> galeria = servicio.agregar(id, "/c.jpg");

        assertThat(productos.findById(id).orElseThrow().getImagenUrl()).isEqualTo("/a.jpg");
        assertThat(galeria).extracting(ImagenProducto::url).containsExactly("/a.jpg", "/b.jpg", "/c.jpg");
        assertThat(galeria).extracting(ImagenProducto::principal).containsExactly(true, false, false);
        assertThat(galeria.getFirst().id()).isNull();
    }

    @Test
    void noPermiteMasDelMaximo() {
        long id = productos.crear("/p.jpg");
        for (int i = 1; i < ProductoImagenService.MAX_IMAGENES; i++) {
            servicio.agregar(id, "/" + i + ".jpg");
        }

        assertThatThrownBy(() -> servicio.validarCupo(id)).isInstanceOf(ImagenInvalidaException.class);
        assertThatThrownBy(() -> servicio.agregar(id, "/extra.jpg")).isInstanceOf(ImagenInvalidaException.class);
        assertThat(servicio.listar(id)).hasSize(ProductoImagenService.MAX_IMAGENES);
    }

    @Test
    void hacerPrincipalIntercambiaConLaAnterior() {
        long id = productos.crear("/p.jpg");
        servicio.agregar(id, "/b.jpg");
        Long idB = servicio.agregar(id, "/c.jpg").get(1).id();

        List<ImagenProducto> galeria = servicio.hacerPrincipal(id, idB);

        assertThat(productos.findById(id).orElseThrow().getImagenUrl()).isEqualTo("/b.jpg");
        assertThat(galeria).extracting(ImagenProducto::url).containsExactly("/b.jpg", "/p.jpg", "/c.jpg");
    }

    @Test
    void eliminarPrincipalPromueveLaPrimeraAdicionalYDevuelveElArchivoLibre() {
        long id = productos.crear("/p.jpg");
        servicio.agregar(id, "/b.jpg");
        servicio.agregar(id, "/c.jpg");

        ProductoImagenService.Resultado r = servicio.eliminarPrincipal(id);

        assertThat(r.urlEliminada()).isEqualTo("/p.jpg");
        assertThat(r.imagenes()).extracting(ImagenProducto::url).containsExactly("/b.jpg", "/c.jpg");
        assertThat(r.imagenes().getFirst().principal()).isTrue();
    }

    @Test
    void eliminarLaUnicaPrincipalDejaElProductoSinFoto() {
        long id = productos.crear("/p.jpg");

        ProductoImagenService.Resultado r = servicio.eliminarPrincipal(id);

        assertThat(r.imagenes()).isEmpty();
        assertThat(productos.findById(id).orElseThrow().getImagenUrl()).isNull();
    }

    @Test
    void eliminarAdicional() {
        long id = productos.crear("/p.jpg");
        Long idB = servicio.agregar(id, "/b.jpg").get(1).id();

        ProductoImagenService.Resultado r = servicio.eliminar(id, idB);

        assertThat(r.urlEliminada()).isEqualTo("/b.jpg");
        assertThat(r.imagenes()).extracting(ImagenProducto::url).containsExactly("/p.jpg");
    }

    @Test
    void unaFotoDeOtroProductoNoSePuedeTocar() {
        long uno = productos.crear("/p1.jpg");
        long otro = productos.crear("/p2.jpg");
        Long ajena = servicio.agregar(otro, "/x.jpg").get(1).id();

        assertThatThrownBy(() -> servicio.eliminar(uno, ajena)).isInstanceOf(ResourceNotFoundException.class);
        assertThatThrownBy(() -> servicio.hacerPrincipal(uno, ajena)).isInstanceOf(ResourceNotFoundException.class);
        assertThat(servicio.listar(otro)).hasSize(2);
    }

    private static final class FakeProductos implements ProductoRepository {
        private final Map<Long, Producto> datos = new HashMap<>();
        private final AtomicLong secuencia = new AtomicLong();

        long crear(String imagenUrl) {
            long id = secuencia.incrementAndGet();
            datos.put(id, new Producto(id, "P" + id, null, "Producto " + id, null, null, 1L, 2L, 3L, imagenUrl, true));
            return id;
        }

        @Override
        public Producto save(Producto producto) {
            datos.put(producto.getId(), producto);
            return producto;
        }

        @Override
        public Optional<Producto> findById(Long id) {
            return Optional.ofNullable(datos.get(id));
        }

        @Override
        public Optional<Producto> findByIdConBloqueo(Long id) {
            return findById(id);
        }

        @Override
        public boolean existsByCodigoInterno(String codigoInterno) {
            return false;
        }

        @Override
        public boolean existsByCodigoBarras(String codigoBarras) {
            return false;
        }

        @Override
        public Optional<Producto> findByCodigoBarras(String codigoBarras) {
            return Optional.empty();
        }

        @Override
        public Optional<String> findMaxCodigoBarrasInterno() {
            return Optional.empty();
        }

        @Override
        public List<Producto> findAll() {
            return List.copyOf(datos.values());
        }

        @Override
        public Pagina<Producto> findAll(int pagina, int tamano) {
            throw new UnsupportedOperationException();
        }
    }

    private static final class FakeImagenes implements ProductoImagenRepository {
        private final Map<Long, ProductoImagen> datos = new HashMap<>();
        private final AtomicLong secuencia = new AtomicLong();

        @Override
        public ProductoImagen save(ProductoImagen imagen) {
            Long id = imagen.id() != null ? imagen.id() : secuencia.incrementAndGet();
            ProductoImagen guardada = new ProductoImagen(id, imagen.productoId(), imagen.url(), imagen.orden());
            datos.put(id, guardada);
            return guardada;
        }

        @Override
        public Optional<ProductoImagen> findById(Long id) {
            return Optional.ofNullable(datos.get(id));
        }

        @Override
        public List<ProductoImagen> findByProductoId(Long productoId) {
            return datos.values().stream()
                    .filter(i -> i.productoId().equals(productoId))
                    .sorted(Comparator.comparingInt(ProductoImagen::orden).thenComparing(ProductoImagen::id))
                    .toList();
        }

        @Override
        public void deleteById(Long id) {
            datos.remove(id);
        }
    }
}
