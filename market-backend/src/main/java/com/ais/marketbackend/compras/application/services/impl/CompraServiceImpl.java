package com.ais.marketbackend.compras.application.services.impl;

import com.ais.marketbackend.auditoria.infrastructure.aop.Auditable;
import com.ais.marketbackend.compras.application.dtos.CompraResumen;
import com.ais.marketbackend.compras.application.dtos.LineaCompraResumen;
import com.ais.marketbackend.compras.application.dtos.NuevaLineaCompra;
import com.ais.marketbackend.compras.application.services.interfaces.CompraService;
import com.ais.marketbackend.compras.domain.model.Compra;
import com.ais.marketbackend.compras.domain.model.LineaCompra;
import com.ais.marketbackend.compras.domain.exception.ReferenciaInvalidaException;
import com.ais.marketbackend.compras.domain.repository.CompraRepository;
import com.ais.marketbackend.cuentasporpagar.application.services.interfaces.CuentaPorPagarService;
import com.ais.marketbackend.inventario.application.services.interfaces.InventarioService;
import com.ais.marketbackend.inventario.domain.model.TipoMovimiento;
import com.ais.marketbackend.productos.application.services.interfaces.CantidadProductoService;
import com.ais.marketbackend.shared.api.ClavesIdempotencia;
import com.ais.marketbackend.shared.domain.Pagina;
import com.ais.marketbackend.shared.exceptions.ClaveIdempotenciaReutilizadaException;
import com.ais.marketbackend.shared.exceptions.ResourceNotFoundException;
import java.util.List;
import java.util.Optional;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * {@code inventarioService}/{@code cuentaPorPagarService} son dependencias
 * cruzadas de módulo permitidas: solo se usan sus puertos
 * {@code application.services.interfaces}. {@code recibir} registra un
 * movimiento COMPRA por línea y crea la cuenta por pagar del proveedor, todo
 * dentro de la misma transacción que el cambio de estado — si cualquier paso
 * falla (p. ej. Inventario rechaza una línea), toda la operación se revierte y
 * la compra permanece en BORRADOR.
 */
@Service
public class CompraServiceImpl implements CompraService {

    private final CompraRepository compraRepository;
    private final InventarioService inventarioService;
    private final CuentaPorPagarService cuentaPorPagarService;
    private final CantidadProductoService cantidadProductoService;

    public CompraServiceImpl(
            CompraRepository compraRepository, InventarioService inventarioService,
            CuentaPorPagarService cuentaPorPagarService, CantidadProductoService cantidadProductoService) {
        this.compraRepository = compraRepository;
        this.inventarioService = inventarioService;
        this.cuentaPorPagarService = cuentaPorPagarService;
        this.cantidadProductoService = cantidadProductoService;
    }

    /**
     * Sin {@code @Transactional} a propósito, igual que {@code VentaServiceImpl.crear}:
     * si dos requests con la misma clave chocan contra la restricción única, la
     * transacción del perdedor quedaría marcada para rollback y no podría devolver
     * la compra del ganador. El {@code save} ya es atómico por sí solo.
     */
    @Override
    @Auditable(accion = "COMPRA_CREADA", entidad = "COMPRA", tiendaIdParam = "tiendaId", entidadIdFromReturn = true)
    public CompraResumen crear(
            Long tiendaId, Long proveedorId, List<NuevaLineaCompra> lineas, String correlationId) {
        lineas.forEach(l -> cantidadProductoService.validarCantidad(l.productoId(), l.cantidad()));
        String clave = ClavesIdempotencia.normalizar(correlationId);
        List<LineaCompra> lineasDominio = lineas.stream()
                .map(l -> LineaCompra.nueva(l.productoId(), l.cantidad(), l.costoUnitario()))
                .toList();
        if (clave != null) {
            Optional<Compra> existente = compraRepository.findByTiendaIdAndCorrelationId(tiendaId, clave);
            if (existente.isPresent()) {
                return reintentoIdempotente(existente.get(), proveedorId, lineasDominio);
            }
        }
        Compra compra = Compra.nueva(proveedorId, tiendaId, lineasDominio, clave);
        try {
            return toResumen(compraRepository.save(compra));
        } catch (ReferenciaInvalidaException e) {
            // El adaptador traduce igual una FK inválida que el choque con la
            // restricción única: si la compra con esa clave ya existe, era la carrera.
            if (clave != null) {
                Optional<Compra> existente = compraRepository.findByTiendaIdAndCorrelationId(tiendaId, clave);
                if (existente.isPresent()) {
                    return reintentoIdempotente(existente.get(), proveedorId, lineasDominio);
                }
            }
            throw e;
        }
    }

    private CompraResumen reintentoIdempotente(Compra existente, Long proveedorId, List<LineaCompra> lineas) {
        if (!existente.coincideCon(proveedorId, lineas)) {
            throw new ClaveIdempotenciaReutilizadaException(existente.getCorrelationId(), "una compra");
        }
        return toResumen(existente);
    }

    @Override
    @Transactional
    @Auditable(accion = "COMPRA_RECIBIDA", entidad = "COMPRA", tiendaIdParam = "tiendaId", entidadIdParam = "id")
    public CompraResumen recibir(Long tiendaId, Long id) {
        Compra compra = obtenerConBloqueoORequerida(tiendaId, id);
        compra.recibir();
        for (LineaCompra linea : compra.getLineas()) {
            inventarioService.registrarMovimiento(
                    tiendaId, linea.getProductoId(), linea.getCantidad(), linea.getCostoUnitario(),
                    TipoMovimiento.COMPRA, id);
        }
        CompraResumen resumen = toResumen(compraRepository.save(compra));
        cuentaPorPagarService.crear(resumen.id(), resumen.proveedorId(), resumen.tiendaId(), resumen.total());
        return resumen;
    }

    @Override
    @Transactional
    @Auditable(accion = "COMPRA_ANULADA", entidad = "COMPRA", tiendaIdParam = "tiendaId", entidadIdParam = "id")
    public CompraResumen anular(Long tiendaId, Long id) {
        Compra compra = obtenerConBloqueoORequerida(tiendaId, id);
        compra.anular();
        return toResumen(compraRepository.save(compra));
    }

    @Override
    public CompraResumen obtener(Long tiendaId, Long id) {
        return toResumen(obtenerORequerida(tiendaId, id));
    }

    @Override
    public List<CompraResumen> listarPorTienda(Long tiendaId) {
        return compraRepository.findByTiendaId(tiendaId).stream().map(this::toResumen).toList();
    }

    @Override
    public Pagina<CompraResumen> listarPorTienda(Long tiendaId, int pagina, int tamano) {
        return compraRepository.findByTiendaId(tiendaId, pagina, tamano).map(this::toResumen);
    }

    private Compra obtenerORequerida(Long tiendaId, Long id) {
        Compra compra = compraRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Compra no encontrada: " + id));
        if (!compra.getTiendaId().equals(tiendaId)) {
            throw new ResourceNotFoundException("Compra no encontrada: " + id);
        }
        return compra;
    }

    /** Igual que {@link #obtenerORequerida}, pero con {@code findByIdConBloqueo} — ver {@code CompraRepository}. */
    private Compra obtenerConBloqueoORequerida(Long tiendaId, Long id) {
        Compra compra = compraRepository.findByIdConBloqueo(id)
                .orElseThrow(() -> new ResourceNotFoundException("Compra no encontrada: " + id));
        if (!compra.getTiendaId().equals(tiendaId)) {
            throw new ResourceNotFoundException("Compra no encontrada: " + id);
        }
        return compra;
    }

    private CompraResumen toResumen(Compra compra) {
        List<LineaCompraResumen> lineas = compra.getLineas().stream()
                .map(l -> new LineaCompraResumen(l.getId(), l.getProductoId(), l.getCantidad(), l.getCostoUnitario()))
                .toList();
        return new CompraResumen(
                compra.getId(), compra.getProveedorId(), compra.getTiendaId(), compra.getFecha(), compra.getEstado(),
                lineas, compra.total());
    }
}
