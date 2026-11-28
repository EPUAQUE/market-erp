import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/application/auth_notifier.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/reset_password_screen.dart';
import '../features/auth/presentation/tienda_picker_screen.dart';
import '../features/caja/presentation/caja_screen.dart';
import '../features/cuentas_por_cobrar/presentation/cuentas_por_cobrar_screen.dart';
import '../features/cuentas_por_pagar/presentation/cuentas_por_pagar_screen.dart';
import '../features/dashboard/presentation/dashboard_router_screen.dart';
import '../features/inventario/presentation/inventario_grupo_screen.dart';
import '../features/impresion/presentation/impresora_screen.dart';
import '../features/inventario/presentation/inventario_ingresos_screen.dart';
import '../features/productos/presentation/alta_rapida_screen.dart';
import '../features/sync/presentation/pendientes_error_screen.dart';
import '../features/ventas/presentation/pos_screen.dart';

class RouterRefreshNotifier extends ChangeNotifier {
  RouterRefreshNotifier(Ref ref) {
    ref.listen(authNotifierProvider, (_, _) => notifyListeners());
    ref.listen(tiendaActivaProvider, (_, _) => notifyListeners());
  }
}

/// Único guard de navegación: sesión + tienda elegida. La ruta inicial tras
/// login es siempre `/pos` — nunca un dashboard (ver CLAUDE.md).
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      if (authState.isLoading) return null;

      final sesion = authState.value;
      final isLoggingIn = state.matchedLocation == '/login';
      final isPickingTienda = state.matchedLocation == '/tienda';
      final isRecuperandoPassword =
          state.matchedLocation == '/olvide-password' ||
          state.matchedLocation == '/restablecer-password';

      if (sesion == null) {
        return (isLoggingIn || isRecuperandoPassword) ? null : '/login';
      }

      final tiendaActiva = ref.read(tiendaActivaProvider);
      if (tiendaActiva == null) {
        return isPickingTienda ? null : '/tienda';
      }

      if (isLoggingIn || isPickingTienda) return '/pos';

      if (state.matchedLocation == '/caja' && !sesion.can('CAJA_VER')) {
        return '/pos';
      }

      if (state.matchedLocation == '/dashboard' &&
          !sesion.can('DASHBOARD_VER')) {
        return '/pos';
      }

      if (state.matchedLocation == '/cuentas-por-cobrar' &&
          !sesion.can('CUENTAS_POR_COBRAR_VER')) {
        return '/pos';
      }

      if (state.matchedLocation == '/cuentas-por-pagar' &&
          !sesion.can('CUENTAS_POR_PAGAR_VER')) {
        return '/pos';
      }

      if (state.matchedLocation == '/inventario-grupo' &&
          !sesion.can('INVENTARIO_VER_GRUPO')) {
        return '/pos';
      }

      if (state.matchedLocation == '/inventario-ingresos' &&
          !sesion.can('INVENTARIO_INGRESOS_VER_GRUPO')) {
        return '/pos';
      }

      if (state.matchedLocation == '/alta-rapida' &&
          !sesion.can('PRODUCTOS_CREAR')) {
        return '/pos';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/olvide-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/restablecer-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),
      GoRoute(
        path: '/tienda',
        builder: (context, state) => const TiendaPickerScreen(),
      ),
      GoRoute(path: '/pos', builder: (context, state) => const PosScreen()),
      GoRoute(path: '/caja', builder: (context, state) => const CajaScreen()),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardRouterScreen(),
      ),
      GoRoute(
        path: '/cuentas-por-cobrar',
        builder: (context, state) => const CuentasPorCobrarScreen(),
      ),
      GoRoute(
        path: '/cuentas-por-pagar',
        builder: (context, state) => const CuentasPorPagarScreen(),
      ),
      GoRoute(
        path: '/inventario-grupo',
        builder: (context, state) => const InventarioGrupoScreen(),
      ),
      GoRoute(
        path: '/inventario-ingresos',
        builder: (context, state) => const InventarioIngresosScreen(),
      ),
      GoRoute(
        path: '/alta-rapida',
        builder: (context, state) => const AltaRapidaScreen(),
      ),
      GoRoute(
        path: '/impresora',
        builder: (context, state) => const ImpresoraScreen(),
      ),
      GoRoute(
        path: '/pendientes-error',
        builder: (context, state) => const PendientesErrorScreen(),
      ),
    ],
  );
});
