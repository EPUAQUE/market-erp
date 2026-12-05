package com.ais.marketbackend.productos.application.services.impl;

import com.ais.marketbackend.productos.application.services.interfaces.CantidadProductoService;
import com.ais.marketbackend.productos.domain.exception.CantidadFraccionariaNoPermitidaException;
import com.ais.marketbackend.productos.domain.model.Producto;
import com.ais.marketbackend.productos.domain.repository.ProductoRepository;
import com.ais.marketbackend.unidadesmedida.application.dtos.UnidadMedidaResumen;
import com.ais.marketbackend.unidadesmedida.application.services.interfaces.UnidadMedidaService;
import java.math.BigDecimal;
import java.util.Optional;
import org.springframework.stereotype.Service;

/**
 * {@code unidadMedidaService} es dependencia cruzada de módulo permitida: solo se
 * usa su puerto {@code application.services.interfaces}.
 */
@Service
public class CantidadProductoServiceImpl implements CantidadProductoService {

    private final ProductoRepository productoRepository;
    private final UnidadMedidaService unidadMedidaService;

    public CantidadProductoServiceImpl(ProductoRepository productoRepository, UnidadMedidaService unidadMedidaService) {
        this.productoRepository = productoRepository;
        this.unidadMedidaService = unidadMedidaService;
    }

    @Override
    public void validarCantidad(Long productoId, BigDecimal cantidad) {
        if (productoId == null || cantidad == null || esEntera(cantidad)) {
            return;
        }
        Optional<Producto> producto = productoRepository.findById(productoId);
        if (producto.isEmpty()) {
            return;
        }
        UnidadMedidaResumen unidad = unidadMedidaService.obtener(producto.get().getUnidadMedidaId());
        if (!unidad.permiteFraccion()) {
            throw new CantidadFraccionariaNoPermitidaException(producto.get().getNombre(), unidad.nombre());
        }
    }

    private static boolean esEntera(BigDecimal cantidad) {
        return cantidad.remainder(BigDecimal.ONE).signum() == 0;
    }
}
