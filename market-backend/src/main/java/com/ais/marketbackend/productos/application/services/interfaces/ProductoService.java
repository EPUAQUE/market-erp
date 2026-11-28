package com.ais.marketbackend.productos.application.services.interfaces;

import com.ais.marketbackend.productos.application.dtos.ProductoResumen;
import com.ais.marketbackend.shared.domain.Pagina;
import java.util.List;
import java.util.Optional;

public interface ProductoService {

    ProductoResumen obtener(Long id);

    Optional<ProductoResumen> buscarPorCodigoBarras(String codigoBarras);

    /** Siguiente código de barras interno libre (EAN-13 "20…"), ver {@code CodigoBarrasInterno}. */
    String siguienteCodigoBarrasInterno();

    ProductoResumen crear(
            String codigoInterno, String codigoBarras, String nombre, String descripcion, String descripcionCorta,
            Long categoriaId, Long marcaId, Long unidadMedidaId, String imagenUrl);

    ProductoResumen actualizar(
            Long id, String codigoBarras, String nombre, String descripcion, String descripcionCorta,
            Long categoriaId, Long marcaId, Long unidadMedidaId, String imagenUrl);

    ProductoResumen actualizarImagen(Long id, String imagenUrl);

    void activar(Long id);

    void desactivar(Long id);

    /** Sin paginar — uso interno. El endpoint público usa la variante paginada. */
    List<ProductoResumen> listar();

    Pagina<ProductoResumen> listar(int pagina, int tamano);
}
