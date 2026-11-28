import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/core/network/api_client.dart';
import 'package:market_pos/core/network/api_exception.dart';
import 'package:market_pos/features/auth/application/auth_notifier.dart';
import 'package:market_pos/features/auth/application/tiendas_provider.dart';
import 'package:market_pos/features/auth/data/tiendas_api.dart';
import 'package:market_pos/features/auth/data/sesion_usuario.dart';
import 'package:market_pos/features/auth/presentation/tienda_picker_screen.dart';

class _SesionFijaAuthNotifier extends AuthNotifier {
  _SesionFijaAuthNotifier(this._sesion);

  final SesionUsuario? _sesion;

  @override
  Future<SesionUsuario?> build() async => _sesion;
}

/// Sin `tiendas`: simula que GET /tiendas falla → el selector cae a los
/// ids de la sesión ("Tienda #id").
class _FakeTiendasApi extends TiendasApi {
  _FakeTiendasApi(this._tiendas) : super(ApiClient.instance);

  final List<TiendaOpcion>? _tiendas;

  @override
  Future<List<TiendaOpcion>> listar() async {
    final tiendas = _tiendas;
    if (tiendas == null) throw ApiException(message: 'sin red');
    return tiendas;
  }
}

Widget _app(SesionUsuario? sesion, {List<TiendaOpcion>? tiendas}) {
  return ProviderScope(
    overrides: [
      authNotifierProvider.overrideWith(() => _SesionFijaAuthNotifier(sesion)),
      tiendasApiProvider.overrideWithValue(_FakeTiendasApi(tiendas)),
    ],
    child: const MaterialApp(home: TiendaPickerScreen()),
  );
}

void main() {
  testWidgets('sin tiendas asignadas muestra el mensaje y el botón Salir', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const SesionUsuario(
          username: 'vendedor',
          permisos: {},
          tiendaIds: {},
          alcanceGlobal: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Este usuario no tiene ninguna tienda asignada.'),
      findsOneWidget,
    );
    expect(find.text('Salir'), findsOneWidget);
    expect(find.text('¿En qué tienda trabajas hoy?'), findsNothing);
  });

  testWidgets('con varias tiendas lista una fila por cada una', (tester) async {
    await tester.pumpWidget(
      _app(
        const SesionUsuario(
          username: 'vendedor',
          permisos: {},
          tiendaIds: {1, 2, 3},
          alcanceGlobal: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('¿En qué tienda trabajas hoy?'), findsOneWidget);
    expect(find.text('Tienda #1'), findsOneWidget);
    expect(find.text('Tienda #2'), findsOneWidget);
    expect(find.text('Tienda #3'), findsOneWidget);
  });

  testWidgets(
    'Continuar empieza deshabilitado y se habilita al elegir una tienda',
    (tester) async {
      await tester.pumpWidget(
        _app(
          const SesionUsuario(
            username: 'vendedor',
            permisos: {},
            tiendaIds: {1, 2},
            alcanceGlobal: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final continuar = find.widgetWithText(FilledButton, 'Continuar');
      expect(tester.widget<FilledButton>(continuar).onPressed, isNull);

      await tester.tap(find.text('Tienda #2'));
      await tester.pumpAndSettle();

      expect(tester.widget<FilledButton>(continuar).onPressed, isNotNull);
    },
  );

  testWidgets('muestra los nombres reales de GET /tiendas, solo activas', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const SesionUsuario(
          username: 'admin',
          permisos: {},
          tiendaIds: {},
          alcanceGlobal: true,
        ),
        tiendas: const [
          TiendaOpcion(id: 1, nombre: 'Tienda Centro'),
          TiendaOpcion(id: 2, nombre: 'Tienda Mixco'),
          TiendaOpcion(id: 3, nombre: 'Cerrada', activa: false),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tienda Centro'), findsOneWidget);
    expect(find.text('Tienda Mixco'), findsOneWidget);
    expect(find.text('Cerrada'), findsNothing);
    // Admin global sin tiendaIds en /me: antes caía en "sin tiendas".
    expect(
      find.text('Este usuario no tiene ninguna tienda asignada.'),
      findsNothing,
    );
  });
}
