package com.ais.marketbackend.inventario.domain.repository;

import com.ais.marketbackend.inventario.domain.model.Inventario;
import com.ais.marketbackend.shared.domain.Pagina;
import java.util.List;
import java.util.Optional;

public interface InventarioRepository {

    Inventario save(Inventario inventario);

    Optional<Inventario> findByTiendaIdAndProductoId(Long tiendaId, Long productoId);

    /**
     * Igual que {@link #findByTiendaIdAndProductoId}, pero con bloqueo pesimista de
     * escritura ({@code PESSIMISTIC_WRITE}) — uso exclusivo del camino de mutación
     * ({@code InventarioServiceImpl.registrarMovimiento}) para serializar movimientos
     * concurrentes sobre la misma fila. Las lecturas puras (ej. {@code obtener()})
     * deben seguir usando la variante sin bloqueo.
     */
    Optional<Inventario> findByTiendaIdAndProductoIdConBloqueo(Long tiendaId, Long productoId);

    /**
     * Crea la fila (existencia y costo en 0) si todavía no existe, sin fallar si ya
     * existe ni si otra transacción la está creando al mismo tiempo ({@code INSERT ...
     * ON CONFLICT DO NOTHING}). Se llama antes de {@link #findByTiendaIdAndProductoIdConBloqueo}
     * para que dos movimientos concurrentes del primer ingreso de un producto se
     * serialicen sobre la misma fila en vez de chocar contra la restricción única: un
     * choque así deja la transacción del llamador (p. ej. {@code CompraServiceImpl.recibir})
     * marcada para rollback, y el reintento ya no puede salvarla.
     */
    void crearSiNoExiste(Long tiendaId, Long productoId);

    /** Sin paginar — uso interno (ej. agregados del dashboard). */
    List<Inventario> findByTiendaId(Long tiendaId);

    Pagina<Inventario> findByTiendaId(Long tiendaId, int pagina, int tamano);
}
