import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/core/connectivity/backend_reachability_provider.dart';
import 'package:market_pos/core/connectivity/connectivity_provider.dart';
import 'package:market_pos/core/db/local_store_provider.dart';
import 'package:market_pos/core/sync/sync_engine.dart';
import 'package:market_pos/features/ventas/application/checkout_notifier.dart';

import '../../support/venta_sync_fakes.dart';
import 'sync_engine_test.dart' show esperarHasta;

/// Hallazgo 1 de la auditoría de Flutter: la cola solo se drenaba en la
/// transición "backend caído → disponible". Al abrir la app con red, o tras un
/// fallo pasajero con la red estable, nada la volvía a intentar.
void main() {
  ({
    ProviderContainer container,
    FakeVentaApiServidor api,
    FakeLocalStoreConVentaPendiente store,
  })
  crearApp() {
    final api = FakeVentaApiServidor();
    final store = FakeLocalStoreConVentaPendiente(
      ventaPendienteFake(correlationId: 'venta-reintento'),
    );
    final container = ProviderContainer(
      overrides: [
        backendAlcanzableProvider.overrideWith((ref) => Stream.value(true)),
        localStoreProvider.overrideWith((ref) async => store),
        ventaApiProvider.overrideWithValue(api),
      ],
    );
    return (container: container, api: api, store: store);
  }

  test('con el backend ya disponible al arrancar, drena sin esperar una '
      'reconexión', () async {
    final app = crearApp();
    addTearDown(app.container.dispose);
    // El backend ya respondió ANTES de crear el motor: no hay transición
    // loading→true que el `ref.listen` pueda ver.
    app.container.listen(backendAlcanzableProvider, (_, _) {});
    await app.container.read(backendAlcanzableProvider.future);
    app.container.listen(syncEngineProvider, (_, _) {});

    await esperarHasta(() => app.store.resuelta);
    expect(app.api.ventas.single.estado, 'COMPLETADA');
    expect(app.store.marcoError, isFalse);
  });

  test('un 503 no marca la venta con error y se reintenta sola al minuto', () {
    fakeAsync((async) {
      final app = crearApp();
      app.api.fallos503RestantesEnCrear = 1;
      app.container.listen(syncEngineProvider, (_, _) {});
      async.flushMicrotasks();

      expect(app.api.llamadasCrear, 1);
      expect(app.store.marcoError, isFalse);
      expect(app.store.resuelta, isFalse);

      async.elapse(SyncEngineNotifier.intervaloReintento);
      async.flushMicrotasks();

      expect(app.api.llamadasCrear, 2);
      expect(app.store.resuelta, isTrue);
      expect(app.store.marcoError, isFalse);
      expect(app.container.read(syncEngineProvider), EstadoConexion.conectado);
      app.container.dispose();
    });
  });
}
