import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/core/connectivity/backend_reachability_provider.dart';
import 'package:market_pos/core/db/local_store_provider.dart';
import 'package:market_pos/core/db/local_store_web.dart';
import 'package:market_pos/core/network/api_client.dart';
import 'package:market_pos/core/network/api_exception.dart';
import 'package:market_pos/core/sync/sync_engine.dart';
import 'package:market_pos/features/ventas/application/checkout_notifier.dart';
import 'package:market_pos/features/ventas/data/venta_api.dart';
import 'package:market_pos/features/ventas/data/venta_pendiente_local.dart';
import 'package:market_pos/features/ventas/domain/carrito.dart';

import 'sync_engine_test.dart' show esperarHasta;

/// Descartar una venta offline atascada no la borra sin rastro: pasa a la cola
/// de descartadas y el motor de sync le avisa al backend, que la deja en su
/// historial.
void main() {
  ({ProviderContainer container, _FakeVentaApi api, _FakeStore store})
  arrancar({ApiException? error, bool backendAlcanzable = true}) {
    final api = _FakeVentaApi(error: error);
    final store = _FakeStore();
    final container = ProviderContainer(
      overrides: [
        backendAlcanzableProvider.overrideWith(
          (ref) => Stream.value(backendAlcanzable),
        ),
        localStoreProvider.overrideWith((ref) async => store),
        ventaApiProvider.overrideWithValue(api),
      ],
    );
    container.listen(syncEngineProvider, (_, _) {});
    return (container: container, api: api, store: store);
  }

  Future<void> descartarLaVenta(ProviderContainer container) async {
    final items = await container.read(pendientesConErrorProvider.future);
    await container.read(syncEngineProvider.notifier).descartar(items.single);
  }

  test('la venta descartada se envía al backend y sale del teléfono', () async {
    final app = arrancar();
    addTearDown(app.container.dispose);

    await descartarLaVenta(app.container);
    await esperarHasta(() => app.store.descartadas.isEmpty);

    final enviada = app.api.enviadas.single;
    expect(enviada.correlationId, 'atascada-1');
    expect(enviada.total, Decimal.parse('17'));
    expect(enviada.motivo, 'Producto no vendible');
    expect(app.store.pendientes, isEmpty);
  });

  test(
    'sin red, la descartada queda en cola y cuenta como pendiente',
    () async {
      final app = arrancar(
        error: ApiException(message: 'sin red', isNetworkError: true),
      );
      addTearDown(app.container.dispose);

      await descartarLaVenta(app.container);
      await esperarHasta(() => app.api.intentos >= 1);
      await Future<void>.delayed(Duration.zero);

      expect(app.store.descartadas, hasLength(1));
      app.container.invalidate(pendientesSincronizarProvider);
      expect(await app.container.read(pendientesSincronizarProvider.future), 1);
    },
  );

  test(
    'un rechazo definitivo del backend no la deja atascada para siempre',
    () async {
      final app = arrancar(
        error: ApiException(message: 'No encontrado', status: 404),
      );
      addTearDown(app.container.dispose);

      await descartarLaVenta(app.container);
      await esperarHasta(() => app.store.descartadas.isEmpty);

      expect(app.api.intentos, 1);
    },
  );
}

class _FakeVentaApi extends VentaApi {
  _FakeVentaApi({this.error}) : super(ApiClient.instance);

  final ApiException? error;
  final List<VentaDescartadaLocal> enviadas = [];
  int intentos = 0;

  @override
  Future<void> registrarDescartada(VentaDescartadaLocal venta) async {
    intentos++;
    final e = error;
    if (e != null) throw e;
    enviadas.add(venta);
  }
}

class _FakeStore extends WebLocalStore {
  _FakeStore();

  final List<VentaPendienteLocal> pendientes = [
    VentaPendienteLocal(
      id: 1,
      correlationId: 'atascada-1',
      tiendaId: 1,
      clienteId: 42,
      clientePendienteLocalId: null,
      lineas: [
        LineaCarrito(
          productoId: 1,
          nombre: 'Arroz',
          precioUnitario: Decimal.parse('8.50'),
          cantidad: Decimal.fromInt(2),
        ),
      ],
      metodoPago: MetodoPago.efectivo.name,
      montoACobrar: Decimal.parse('17'),
      creadaEn: DateTime(2026, 12, 7, 10),
      mensajeError: 'Producto no vendible',
    ),
  ];
  final List<VentaDescartadaLocal> descartadas = [];

  @override
  bool get disponible => true;

  @override
  Future<List<VentaPendienteLocal>> listarVentasPendientesConError() async =>
      pendientes.where((v) => v.mensajeError != null).toList();

  @override
  Future<int> contarVentasPendientes() async => pendientes.length;

  @override
  Future<void> descartarVentaPendiente(int id, DateTime descartadaEn) async {
    final venta = pendientes.firstWhere((v) => v.id == id);
    pendientes.remove(venta);
    descartadas.add(
      VentaDescartadaLocal(
        id: venta.id,
        correlationId: venta.correlationId,
        tiendaId: venta.tiendaId,
        lineas: venta.lineas,
        metodoPago: venta.metodoPago,
        total: venta.lineas.fold(Decimal.zero, (s, l) => s + l.subtotal),
        motivo: venta.mensajeError,
        creadaEn: venta.creadaEn,
        descartadaEn: descartadaEn,
      ),
    );
  }

  @override
  Future<List<VentaDescartadaLocal>> listarVentasDescartadas() async =>
      List.of(descartadas);

  @override
  Future<void> eliminarVentaDescartada(int id) async {
    descartadas.removeWhere((d) => d.id == id);
  }

  @override
  Future<int> contarVentasDescartadas() async => descartadas.length;
}
