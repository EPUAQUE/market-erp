package com.ais.marketbackend.compras.application.services.interfaces;

import com.ais.marketbackend.compras.application.dtos.CompraResumen;
import com.ais.marketbackend.compras.application.dtos.NuevaLineaCompra;
import com.ais.marketbackend.shared.domain.Pagina;
import java.util.List;

public interface CompraService {

    /**
     * {@code correlationId} opcional: con él, reenviar la misma compra (doble clic,
     * respuesta perdida) devuelve la ya creada; con otro contenido, 409.
     */
    CompraResumen crear(Long tiendaId, Long proveedorId, List<NuevaLineaCompra> lineas, String correlationId);

    /** Transiciona BORRADOR -> RECIBIDA y registra un movimiento COMPRA en Inventario por cada línea. */
    CompraResumen recibir(Long tiendaId, Long id);

    CompraResumen anular(Long tiendaId, Long id);

    CompraResumen obtener(Long tiendaId, Long id);

    /** Lista completa, sin paginar — para consumo interno entre módulos (ver ReporteServiceImpl). */
    List<CompraResumen> listarPorTienda(Long tiendaId);

    Pagina<CompraResumen> listarPorTienda(Long tiendaId, int pagina, int tamano);
}
