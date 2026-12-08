import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/core/connectivity/backend_reachability_provider.dart';
import 'package:market_pos/core/db/local_store_provider.dart';
import 'package:market_pos/core/network/api_exception.dart';
import 'package:market_pos/core/sync/sync_engine.dart';
import 'package:market_pos/features/clientes/application/clientes_provider.dart';
import 'package:market_pos/features/ventas/application/checkout_notifier.dart';

import '../../support/venta_sync_fakes.dart';
import 'sync_engine_test.dart' show esperarHasta;

/// Una venta offline a Consumidor Final se encola sin cliente (`clienteId`
/// nulo): el id real se pide al backend al sincronizar, en vez de suponer `1`.
void main() {
  ({
    ProviderContainer container,
    FakeVentaApiServidor ventas,
    FakeClientesApiConsumidorFinal clientes,
    FakeLocalStoreConVentaPendiente store,
  })
  arrancar(FakeClientesApiConsumidorFinal clientes) {
    final ventas = FakeVentaApiServidor();
    final store = FakeLocalStoreConVentaPendiente(
      ventaPendienteFake(correlationId: 'cf-1', consumidorFinal: true),
    );
    final container = ProviderContainer(
      overrides: [
        backendAlcanzableProvider.overrideWith((ref) => Stream.value(true)),
        localStoreProvider.overrideWith((ref) async => store),
        ventaApiProvider.overrideWithValue(ventas),
        clientesApiProvider.overrideWithValue(clientes),
      ],
    );
    container.listen(syncEngineProvider, (_, _) {});
    return (
      container: container,
      ventas: ventas,
      clientes: clientes,
      store: store,
    );
  }

  test(
    'crea la venta con el id de Consumidor Final que da el backend',
    () async {
      final app = arrancar(
        FakeClientesApiConsumidorFinal(idConsumidorFinal: 77),
      );
      addTearDown(app.container.dispose);

      await esperarHasta(() => app.store.resuelta);

      expect(app.ventas.ultimoClienteId, 77);
      expect(app.store.marcoError, isFalse);
    },
  );

  test(
    'sin red al pedir Consumidor Final: la venta sigue en cola sin error',
    () async {
      final app = arrancar(
        FakeClientesApiConsumidorFinal(
          error: ApiException(message: 'sin red', status: 503),
        ),
      );
      addTearDown(app.container.dispose);

      await esperarHasta(() => app.clientes.llamadas >= 1);
      await Future<void>.delayed(Duration.zero);

      expect(app.ventas.llamadasCrear, 0);
      expect(app.store.resuelta, isFalse);
      expect(app.store.marcoError, isFalse);
    },
  );
}
