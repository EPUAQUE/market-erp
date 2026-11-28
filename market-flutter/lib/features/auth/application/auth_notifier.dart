import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/db/local_store_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/token_service.dart';
import '../data/auth_api.dart';
import '../data/biometria_prefs.dart';
import '../data/sesion_usuario.dart';

final authApiProvider = Provider<AuthApi>((ref) => AuthApi(ApiClient.instance));

/// `null` = no autenticado. El acceso token vive solo en [TokenService]
/// (memoria) — este notifier solo orquesta login/logout/refresh de sesión.
class AuthNotifier extends AsyncNotifier<SesionUsuario?> {
  @override
  Future<SesionUsuario?> build() async {
    ApiClient.instance.onUnauthorized = () {
      state = const AsyncData(null);
      ref.read(tiendaActivaProvider.notifier).seleccionar(null);
    };
    return null;
  }

  Future<void> login(String username, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final api = ref.read(authApiProvider);
      final token = await api.login(username, password);
      TokenService.instance.set(token);
      final sesion = await api.me();
      await _seleccionarTiendaInicial(sesion);
      return sesion;
    });
  }

  /// Con una sola tienda asignada no tiene sentido pedir que la elija. Con
  /// varias, se reusa la última elegida en este dispositivo si el usuario
  /// todavía tiene acceso a ella; si no, queda `null` y el router muestra
  /// TiendaPickerScreen.
  Future<void> _seleccionarTiendaInicial(SesionUsuario sesion) async {
    final notifier = ref.read(tiendaActivaProvider.notifier);
    if (sesion.tiendaIds.length == 1) {
      notifier.seleccionar(sesion.tiendaIds.first);
      return;
    }
    // canAccessTienda (no tiendaIds.contains): un admin con alcance global
    // puede tener tiendaIds vacío y aun así acceder a todas.
    final ultima = await leerUltimaTienda();
    if (ultima != null && sesion.canAccessTienda(ultima)) {
      notifier.seleccionar(ultima);
    }
  }

  /// Reanuda la sesión gatillado tras una verificación biométrica exitosa
  /// (`LoginScreen`). Primero intenta la cookie de refresh (rápido, no
  /// requiere red al backend de login); si ya expiró o nunca existió, cae a
  /// la contraseña guardada en el almacén seguro (`biometria_prefs.dart`) y
  /// hace un login real con ella — así la huella sigue funcionando aunque el
  /// refresh token haya vencido, pedido explícito del cliente. `false` si
  /// tampoco hay contraseña guardada o esta ya no es válida (p. ej. la
  /// cambiaron); quien llama cae de vuelta al formulario normal en ese caso.
  Future<bool> reanudarConHuella() async {
    state = const AsyncLoading();
    final refrescado = await ApiClient.instance.refrescarSesion();
    if (refrescado) {
      state = await AsyncValue.guard(() async {
        final api = ref.read(authApiProvider);
        final sesion = await api.me();
        await _seleccionarTiendaInicial(sesion);
        return sesion;
      });
      if (!state.hasError) return true;
    }

    final credencial = await leerCredencialHuella();
    if (credencial == null) {
      state = const AsyncData(null);
      return false;
    }
    state = await AsyncValue.guard(() async {
      final api = ref.read(authApiProvider);
      final token = await api.login(credencial.usuario, credencial.password);
      TokenService.instance.set(token);
      final sesion = await api.me();
      await _seleccionarTiendaInicial(sesion);
      return sesion;
    });
    if (state.hasError) {
      // Solo un rechazo de credenciales (401/400) prueba que la contraseña
      // guardada ya no sirve. Sin red, servidor reiniciando (502/503), etc.
      // NO se borra: sigue sirviendo en cuanto el servidor responda.
      // `state.error` queda para que LoginScreen muestre el mensaje.
      final error = state.error;
      final credencialRechazada =
          error is ApiException && (error.status == 401 || error.status == 400);
      if (!credencialRechazada) return false;
      // Contraseña guardada ya no sirve (la cambiaron, cuenta bloqueada,
      // etc.) — no insistir con ella en el próximo intento.
      await borrarCredencialHuella();
      await guardarHuellaHabilitada(false);
      return false;
    }
    return true;
  }

  /// No limpia sola sin más: quien la llama (`cerrarSesionConConfirmacion`)
  /// ya confirmó que no hay pendientes sin sincronizar, o que el usuario
  /// aceptó perderlos — de lo contrario un logout borraría ventas/
  /// movimientos/clientes offline reales, no solo el mirror de catálogo.
  Future<void> logout() async {
    final api = ref.read(authApiProvider);
    try {
      await api.logout();
    } finally {
      TokenService.instance.clear();
      await ApiClient.instance.clearCookies();
      // La huella guardada NO se borra al salir (decisión del cliente,
      // 2026-11-28): en esta etapa cada celular es de un solo usuario y la
      // huella sustituye a la contraseña — "Salir" solo cierra la sesión.
      // Para quitarla: "Usar otra cuenta" en LoginScreen.
      final store = await ref.read(localStoreProvider.future);
      await store.limpiarTodo();
      ref.read(tiendaActivaProvider.notifier).seleccionar(null);
      state = const AsyncData(null);
    }
  }
}

final authNotifierProvider =
    AsyncNotifierProvider<AuthNotifier, SesionUsuario?>(AuthNotifier.new);

/// Tienda elegida al login — se mantiene fija durante toda la sesión, a
/// diferencia del backoffice no hay switcher.
class TiendaActivaNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  /// Se recuerda en el dispositivo (para el próximo login), pero un `null`
  /// (logout) NO borra lo recordado — es justo lo que se quiere reusar.
  void seleccionar(int? tiendaId) {
    state = tiendaId;
    if (tiendaId != null) guardarUltimaTienda(tiendaId);
  }
}

final tiendaActivaProvider = NotifierProvider<TiendaActivaNotifier, int?>(
  TiendaActivaNotifier.new,
);
