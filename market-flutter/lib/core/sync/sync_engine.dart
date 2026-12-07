import 'dart:async';
import 'dart:developer' as developer;

import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/caja/application/caja_provider.dart';
import '../../features/caja/data/movimiento_caja_pendiente_local.dart';
import '../../features/clientes/application/clientes_provider.dart';
import '../../features/clientes/data/cliente_pendiente_local.dart';
import '../../features/ventas/application/checkout_notifier.dart';
import '../../features/ventas/data/venta.dart';
import '../../features/ventas/data/venta_api.dart';
import '../../features/ventas/data/venta_pendiente_local.dart';
import '../connectivity/backend_reachability_provider.dart';
import '../connectivity/connectivity_provider.dart';
import '../db/local_store.dart';
import '../db/local_store_provider.dart';
import '../network/api_exception.dart';

/// Drena las colas offline (clientes, ventas, movimientos de caja) al
/// reconectar — cada una FIFO por `creadaEn`. El orden entre colas SÍ
/// importa ahora: clientes siempre antes que ventas, porque una venta
/// offline puede referenciar un cliente creado en la misma sesión offline
/// todavía sin sincronizar (`VentaPendienteLocal.clientePendienteLocalId`,
/// ver `ClienteSelectorSheet`) — `_sincronizarVenta` necesita que ese
/// cliente ya haya tenido su oportunidad de sincronizar en esta misma
/// pasada para poder resolver su id real. Un fallo de *red* detiene el
/// drenado de ESA cola (se reintenta en la próxima reconexión, sin perder
/// el orden); un fallo de *negocio* (ej. producto ya no vendible, cliente
/// duplicado) marca ese ítem con `mensajeError` y sigue con los
/// siguientes — no bloquea la cola por un ítem que un encargado debe
/// revisar a mano. Una venta cuyo cliente pendiente todavía no sincroniza
/// (ni con éxito ni con error) se trata como un fallo de red: se reintenta
/// en el próximo drenado sin marcar error.
class SyncEngineNotifier extends Notifier<EstadoConexion> {
  bool _drenando = false;

  /// Cada cuánto se reintenta la cola mientras haya pendientes y el backend
  /// responda. Antes solo se drenaba en la transición caído→disponible: una
  /// venta que fallaba por timeout con la red estable (o que quedó en la cola
  /// al cerrar la app) no se volvía a intentar hasta el próximo corte de red —
  /// horas sin subir y el vendedor sin poder cerrar sesión.
  static const intervaloReintento = Duration(minutes: 1);

  @override
  EstadoConexion build() {
    // Escucha alcanzabilidad real del backend, no solo la interfaz de red:
    // "Wi-Fi activo con backend caído" ahora también deja el estado en
    // `sinConexion` (antes se quedaba `conectado` sin intentar drenar nunca,
    // porque `redDisponibleProvider` no distinguía ese caso).
    ref.listen(backendAlcanzableProvider, (previous, next) {
      final alcanzable = next.value;
      if (alcanzable == null) return;
      if (alcanzable) {
        _drenarCola();
      } else {
        state = EstadoConexion.sinConexion;
      }
    });

    final temporizador = Timer.periodic(intervaloReintento, (_) {
      if (ref.read(backendAlcanzableProvider).value == true) {
        unawaited(_drenarCola());
      }
    });
    ref.onDispose(temporizador.cancel);

    final actual = ref.read(backendAlcanzableProvider).value ?? false;
    if (actual) {
      // Al abrir la app con red ya disponible no hay transición que escuchar:
      // sin esto, lo que quedó en cola de la sesión anterior esperaba a un
      // corte y reconexión para subir.
      Future.microtask(_drenarCola);
    }
    return actual ? EstadoConexion.conectado : EstadoConexion.sinConexion;
  }

  Future<void> _drenarCola() async {
    if (_drenando) return;
    _drenando = true;
    try {
      final store = await ref.read(localStoreProvider.future);
      if (!store.disponible || !await _hayPendientes(store)) {
        // Sin nada que subir no se pasa por "Sincronizando": el reintento
        // periódico haría parpadear el indicador cada minuto.
        state = EstadoConexion.conectado;
        return;
      }
      state = EstadoConexion.sincronizando;
      final clientesPendientes = await store.listarClientesPendientes();
      for (final cliente in clientesPendientes) {
        final exito = await _sincronizarCliente(store, cliente);
        if (!exito) break;
      }

      final pendientes = await store.listarVentasPendientes();
      for (final venta in pendientes) {
        final exito = await _sincronizarVenta(store, venta);
        if (!exito) break;
      }

      final movimientosPendientes = await store
          .listarMovimientosCajaPendientes();
      for (final movimiento in movimientosPendientes) {
        final exito = await _sincronizarMovimientoCaja(store, movimiento);
        if (!exito) break;
      }

      final descartadas = await store.listarVentasDescartadas();
      for (final descartada in descartadas) {
        final exito = await _reportarVentaDescartada(store, descartada);
        if (!exito) break;
      }

      // Minimiza cuánto tiempo vive en el dispositivo el nombre/teléfono/NIT
      // de un cliente dado de alta offline: una vez sincronizada la última
      // venta que lo referenciaba, la fila de mapeo ya no hace falta (ver
      // `marcarClientePendienteSincronizado`/`_resolverClientePendiente`).
      await store.limpiarClientesPendientesSincronizadosSinReferencia();

      state = EstadoConexion.conectado;
    } catch (error, stack) {
      // Un error inesperado (Isar, bug) dejaba el indicador pegado en
      // "Sincronizando". Lo pendiente sigue en la cola; el próximo ciclo
      // periódico lo vuelve a intentar. Se registra con su stack para que
      // no se pierda en silencio (visible con `flutter logs` / logcat).
      developer.log(
        'Error inesperado al sincronizar la cola offline',
        name: 'SyncEngine',
        error: error,
        stackTrace: stack,
      );
      state = EstadoConexion.conectado;
    } finally {
      _drenando = false;
      ref.invalidate(pendientesConErrorProvider);
      ref.invalidate(pendientesSincronizarProvider);
    }
  }

  /// Solo lo que de verdad se va a intentar: los `contar*` incluyen los ítems
  /// marcados con error, que el drenado salta (esperan REINTENTAR a mano).
  Future<bool> _hayPendientes(LocalStore store) async {
    return (await store.listarClientesPendientes()).isNotEmpty ||
        (await store.listarVentasPendientes()).isNotEmpty ||
        (await store.contarVentasDescartadas()) > 0 ||
        (await store.listarMovimientosCajaPendientes()).isNotEmpty;
  }

  /// Limpia `mensajeError` del ítem y dispara un drenado inmediato — no hace
  /// falta esperar al próximo evento de reconexión para que se reintente.
  Future<void> reintentar(ItemPendienteConError item) async {
    final store = await ref.read(localStoreProvider.future);
    switch (item.tipo) {
      case TipoPendiente.venta:
        await store.reintentarVentaPendiente(item.id);
      case TipoPendiente.movimientoCaja:
        await store.reintentarMovimientoCajaPendiente(item.id);
      case TipoPendiente.cliente:
        await store.reintentarClientePendiente(item.id);
    }
    ref.invalidate(pendientesConErrorProvider);
    ref.invalidate(pendientesSincronizarProvider);
    unawaited(_drenarCola());
  }

  /// Descarta el ítem sin volver a intentarlo (no hay "recuperar"), por eso la
  /// pantalla exige confirmación antes de llamar esto. Una venta no desaparece
  /// sin rastro: pasa a la cola de descartadas y se le avisa al backend, que
  /// la deja en su historial ("Ventas descartadas" en el backoffice).
  Future<void> descartar(ItemPendienteConError item) async {
    final store = await ref.read(localStoreProvider.future);
    switch (item.tipo) {
      case TipoPendiente.venta:
        await store.descartarVentaPendiente(item.id, DateTime.now());
      case TipoPendiente.movimientoCaja:
        await store.eliminarMovimientoCajaPendiente(item.id);
      case TipoPendiente.cliente:
        await store.eliminarClientePendiente(item.id);
    }
    ref.invalidate(pendientesConErrorProvider);
    ref.invalidate(pendientesSincronizarProvider);
    if (item.tipo == TipoPendiente.venta) unawaited(_drenarCola());
  }

  Future<bool> _sincronizarVenta(
    LocalStore store,
    VentaPendienteLocal venta,
  ) async {
    int clienteId;
    if (venta.clientePendienteLocalId == null && venta.clienteId == null) {
      // Venta offline a Consumidor Final: el id se resuelve acá, con red, en
      // vez de suponer uno al vender (antes se usaba `1` si la app no lo había
      // consultado en esa sesión, y en otra base el 1 puede ser un cliente real).
      try {
        clienteId =
            (await ref.read(clientesApiProvider).obtenerConsumidorFinal()).id;
      } on ApiException catch (error) {
        if (error.esTransitorio) return false;
        await store.marcarVentaPendienteConError(venta.id, error.message);
        return true;
      }
    } else if (venta.clientePendienteLocalId == null) {
      clienteId = venta.clienteId!;
    } else {
      final resuelto = await _resolverClientePendiente(
        store,
        venta,
        venta.clientePendienteLocalId!,
      );
      switch (resuelto) {
        case _ClientePendienteAunNoListo():
          return false;
        case _ClientePendienteFalloPermanente():
          return true;
        case _ClientePendienteResuelto(:final clienteServidorId):
          clienteId = clienteServidorId;
      }
    }

    final ventaApi = ref.read(ventaApiProvider);
    final Venta creada;
    try {
      creada = await ventaApi.crear(
        tiendaId: venta.tiendaId,
        clienteId: clienteId,
        lineas: venta.lineas,
        metodoPago: metodoPagoFromJson(venta.metodoPago),
        correlationId: venta.correlationId,
      );
    } on ApiException catch (error) {
      if (error.esTransitorio) return false;
      await store.marcarVentaPendienteConError(venta.id, error.message);
      return true;
    }

    try {
      // `completar()` ya resuelve el ingreso inmediato y la cuenta por
      // cobrar por sí mismo según el método de pago (ver CLAUDE.md, "Flujo
      // contable correcto de ventas") — la cola offline no soporta Mixto
      // (ver `CheckoutNotifier`), así que nunca hace falta mandar desglose
      // acá: EFECTIVO/TARJETA/TRANSFERENCIA se cobran por el total sin más,
      // CREDITO no tiene pago inmediato.
      await ventaApi.completar(tiendaId: venta.tiendaId, ventaId: creada.id);
    } on ApiException catch (error) {
      if (error.esTransitorio) return false;
      if (error.code == 'ESTADO_VENTA_INVALIDO' &&
          await ventaYaQuedoCompletada(
            ventaApi,
            tiendaId: venta.tiendaId,
            ventaId: creada.id,
          )) {
        // Un `completar()` de un intento anterior probablemente sí tuvo
        // éxito en el servidor y solo se perdió la respuesta por la red —
        // reintentar completar() sobre una venta ya COMPLETADA lanza este
        // mismo error de negocio, que sin esta comprobación se marcaba como
        // fallo permanente aunque la venta ya estuviera bien.
        await store.eliminarVentaPendiente(venta.id);
        return true;
      }
      await store.marcarVentaPendienteConError(venta.id, error.message);
      return true;
    }

    await store.eliminarVentaPendiente(venta.id);
    return true;
  }

  /// Resuelve el id real de servidor de un cliente creado offline en la
  /// misma sesión, referenciado por `clientePendienteLocalId`. Nunca lanza:
  /// cada desenlace posible (todavía no sincroniza / falló para siempre /
  /// resuelto) es un caso explícito de [_ResolucionClientePendiente].
  Future<_ResolucionClientePendiente> _resolverClientePendiente(
    LocalStore store,
    VentaPendienteLocal venta,
    int clientePendienteLocalId,
  ) async {
    final clientePendiente = await store.obtenerClientePendiente(
      clientePendienteLocalId,
    );
    if (clientePendiente == null) {
      // No debería pasar (nada borra un ClientePendienteIsar mientras algo
      // lo referencie), pero si pasa no hay nada que reintentar solo.
      await store.marcarVentaPendienteConError(
        venta.id,
        'El cliente asociado a esta venta ya no existe localmente.',
      );
      return const _ClientePendienteFalloPermanente();
    }
    if (clientePendiente.mensajeError != null) {
      await store.marcarVentaPendienteConError(
        venta.id,
        'El cliente asociado no se pudo sincronizar: '
        '${clientePendiente.mensajeError}',
      );
      return const _ClientePendienteFalloPermanente();
    }
    final clienteServidorId = clientePendiente.clienteServidorId;
    if (clienteServidorId == null) {
      // Todavía no sincroniza. Clientes siempre se drenan antes que ventas
      // en la misma pasada de _drenarCola, así que si sigue nulo aquí es
      // porque ese drenado se detuvo antes de llegar a este cliente (fallo
      // de red), no porque haya fallado — se reintenta en el próximo.
      return const _ClientePendienteAunNoListo();
    }
    return _ClientePendienteResuelto(clienteServidorId);
  }

  Future<bool> _sincronizarCliente(
    LocalStore store,
    ClientePendienteLocal cliente,
  ) async {
    try {
      final creado = await ref
          .read(clientesApiProvider)
          .crear(
            nombre: cliente.nombre,
            telefono: cliente.telefono,
            nit: cliente.nit,
            limiteCredito: cliente.limiteCredito,
            correlationId: cliente.correlationId,
          );
      ref.invalidate(clientesProvider);
      // No se borra (a diferencia de ventas/movimientos): una venta
      // encolada puede seguir referenciando este cliente por
      // clientePendienteLocalId hasta que ella misma sincronice — ver
      // _resolverClientePendiente.
      await store.marcarClientePendienteSincronizado(cliente.id, creado.id);
      return true;
    } on ApiException catch (error) {
      if (error.esTransitorio) return false;
      await store.marcarClientePendienteConError(cliente.id, error.message);
      return true;
    }
  }

  /// `false` = parar el drenado de esta cola y reintentar en el próximo ciclo
  /// (fallo transitorio). Un rechazo definitivo (ej. 404 de un backend sin
  /// este endpoint todavía, o 400) no se reintenta para siempre: bloquearía el
  /// cierre de sesión sin salida (las descartadas cuentan como pendientes), así
  /// que se registra en el log y se suelta.
  Future<bool> _reportarVentaDescartada(
    LocalStore store,
    VentaDescartadaLocal venta,
  ) async {
    try {
      await ref.read(ventaApiProvider).registrarDescartada(venta);
    } on ApiException catch (error) {
      if (error.esTransitorio) return false;
      developer.log(
        'El backend rechazó el aviso de una venta descartada; se pierde el rastro',
        name: 'SyncEngine',
        error:
            '${error.status} ${error.code}: ${error.message} '
            '(correlationId ${venta.correlationId})',
      );
    }
    await store.eliminarVentaDescartada(venta.id);
    return true;
  }

  Future<bool> _sincronizarMovimientoCaja(
    LocalStore store,
    MovimientoCajaPendienteLocal movimiento,
  ) async {
    try {
      await ref
          .read(cajaApiProvider)
          .registrarMovimiento(
            tiendaId: movimiento.tiendaId,
            tipo: movimiento.tipo,
            concepto: movimiento.concepto,
            monto: movimiento.monto,
            correlationId: movimiento.correlationId,
          );
      ref.invalidate(cajaAbiertaProvider(movimiento.tiendaId));
      await store.eliminarMovimientoCajaPendiente(movimiento.id);
      return true;
    } on ApiException catch (error) {
      if (error.esTransitorio) return false;
      await store.marcarMovimientoCajaPendienteConError(
        movimiento.id,
        error.message,
      );
      return true;
    }
  }
}

final syncEngineProvider = NotifierProvider<SyncEngineNotifier, EstadoConexion>(
  SyncEngineNotifier.new,
);

/// Cuántos ítems (ventas + clientes + movimientos de caja) siguen esperando
/// sincronizar en total (incluye los marcados con error, que un encargado
/// debe revisar manualmente — no se reintentan solos).
final pendientesSincronizarProvider = FutureProvider<int>((ref) async {
  final store = await ref.watch(localStoreProvider.future);
  final ventas = await store.contarVentasPendientes();
  final descartadas = await store.contarVentasDescartadas();
  final clientes = await store.contarClientesPendientes();
  final movimientos = await store.contarMovimientosCajaPendientes();
  return ventas + descartadas + clientes + movimientos;
});

enum TipoPendiente { venta, movimientoCaja, cliente }

/// Vista aplanada de los 3 tipos de ítem con `mensajeError` — lo que ve
/// `PendientesErrorScreen`. No lleva la entidad original completa porque cada
/// tipo tiene forma distinta; solo lo necesario para mostrar la tarjeta y
/// disparar reintentar/descartar por `tipo`+`id`.
class ItemPendienteConError {
  const ItemPendienteConError({
    required this.tipo,
    required this.id,
    required this.titulo,
    required this.subtitulo,
    required this.mensajeError,
    required this.creadaEn,
  });

  final TipoPendiente tipo;
  final int id;
  final String titulo;
  final String subtitulo;
  final String mensajeError;
  final DateTime creadaEn;
}

final pendientesConErrorProvider = FutureProvider<List<ItemPendienteConError>>((
  ref,
) async {
  final store = await ref.watch(localStoreProvider.future);
  final ventas = await store.listarVentasPendientesConError();
  final movimientos = await store.listarMovimientosCajaPendientesConError();
  final clientes = await store.listarClientesPendientesConError();

  final items = [
    for (final v in ventas)
      ItemPendienteConError(
        tipo: TipoPendiente.venta,
        id: v.id,
        titulo: 'Venta — Q ${_totalVenta(v)}',
        subtitulo: '${v.lineas.length} línea(s) · ${v.metodoPago}',
        mensajeError: v.mensajeError ?? '',
        creadaEn: v.creadaEn,
      ),
    for (final m in movimientos)
      ItemPendienteConError(
        tipo: TipoPendiente.movimientoCaja,
        id: m.id,
        titulo: 'Movimiento de caja — Q ${m.monto}',
        subtitulo: m.concepto,
        mensajeError: m.mensajeError ?? '',
        creadaEn: m.creadaEn,
      ),
    for (final c in clientes)
      ItemPendienteConError(
        tipo: TipoPendiente.cliente,
        id: c.id,
        titulo: 'Cliente nuevo — ${c.nombre}',
        subtitulo: c.nit ?? c.telefono ?? 'Sin NIT ni teléfono',
        mensajeError: c.mensajeError ?? '',
        creadaEn: c.creadaEn,
      ),
  ];
  items.sort((a, b) => a.creadaEn.compareTo(b.creadaEn));
  return items;
});

Decimal _totalVenta(VentaPendienteLocal venta) => venta.lineas.fold(
  Decimal.zero,
  (total, linea) => total + linea.precioUnitario * linea.cantidad.toDecimal(),
);

/// Desenlaces posibles de resolver el cliente pendiente de una venta offline
/// — ver `SyncEngineNotifier._resolverClientePendiente`.
sealed class _ResolucionClientePendiente {
  const _ResolucionClientePendiente();
}

class _ClientePendienteAunNoListo extends _ResolucionClientePendiente {
  const _ClientePendienteAunNoListo();
}

class _ClientePendienteFalloPermanente extends _ResolucionClientePendiente {
  const _ClientePendienteFalloPermanente();
}

class _ClientePendienteResuelto extends _ResolucionClientePendiente {
  const _ClientePendienteResuelto(this.clienteServidorId);
  final int clienteServidorId;
}
