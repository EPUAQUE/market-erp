import 'package:biometric_storage/biometric_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bandera "usar huella la próxima vez" — independiente de
/// `_usuarioRecordadoKey` (`login_screen.dart`). Solo gatilla
/// `AuthNotifier.reanudarConHuella()`.
const huellaHabilitadaKey = 'inven365-huella-habilitada';

/// Última tienda elegida en este dispositivo — para no pedir el selector de
/// tienda en cada ingreso a quien tiene varias asignadas. No es sensible
/// (solo un id); vive en SharedPreferences, no en el almacén seguro.
const _ultimaTiendaPref = 'inven365-ultima-tienda';

Future<int?> leerUltimaTienda() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getInt(_ultimaTiendaPref);
}

Future<void> guardarUltimaTienda(int tiendaId) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt(_ultimaTiendaPref, tiendaId);
}

Future<bool> leerHuellaHabilitada() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(huellaHabilitadaKey) ?? false;
}

Future<void> guardarHuellaHabilitada(bool habilitada) async {
  final prefs = await SharedPreferences.getInstance();
  if (habilitada) {
    await prefs.setBool(huellaHabilitadaKey, true);
  } else {
    await prefs.remove(huellaHabilitadaKey);
  }
}

class CredencialHuella {
  const CredencialHuella({required this.usuario, required this.password});

  final String usuario;
  final String password;
}

/// El usuario canceló el diálogo de huella: no es un error, no se borra nada.
class HuellaCancelada implements Exception {
  const HuellaCancelada();
}

/// Contraseña cifrada con una llave que exige la huella para usarse.
abstract class BovedaHuella {
  /// Abre el diálogo de huella. `null` si no hay nada guardado, o si la llave
  /// quedó invalidada (se registró una huella nueva en el celular).
  Future<String?> leer();

  /// Abre el diálogo de huella para cifrar.
  Future<void> escribir(String valor);

  Future<void> borrar();
}

/// Almacén sin huella (Keystore/Keychain vía `flutter_secure_storage`): el
/// nombre de usuario, que se muestra antes de pedir la huella, y la contraseña
/// de versiones anteriores de la app, que se migra a la bóveda.
abstract class AlmacenSinHuella {
  Future<String?> leer(String clave);
  Future<void> escribir(String clave, String valor);
  Future<void> borrar(String clave);
}

/// Guarda usuario + contraseña para entrar solo con huella (pedido del
/// cliente, ver CLAUDE.md "Login con huella digital").
///
/// La contraseña va cifrada con una llave del Android Keystore / iOS Keychain
/// que solo se puede usar tras una huella válida (`biometric_storage`). Antes
/// iba en `flutter_secure_storage`, legible por cualquier proceso con root;
/// ahora sin la huella del dueño no se puede descifrar, ni con root.
class CredencialesHuella {
  CredencialesHuella(this._boveda, this._almacen);

  final BovedaHuella _boveda;
  final AlmacenSinHuella _almacen;

  static const usuarioKey = 'inven365-huella-usuario'; // gitleaks:allow

  /// Donde las versiones anteriores guardaban la contraseña sin atarla a la
  /// huella. Se migra en el primer ingreso con huella y se borra.
  static const passwordLegadoKey = 'inven365-huella-password'; // gitleaks:allow

  /// Sin pedir huella: solo para mostrar "Hola, usuario".
  Future<String?> leerUsuario() => _almacen.leer(usuarioKey);

  /// Pide la huella y devuelve la credencial. `null` si no hay contraseña
  /// guardada o si la llave quedó invalidada (huella nueva registrada en el
  /// celular): hay que volver a entrar con contraseña. Lanza
  /// [HuellaCancelada] si el usuario cierra el diálogo.
  Future<CredencialHuella?> leer() async {
    final usuario = await _almacen.leer(usuarioKey);
    if (usuario == null) return null;

    final legado = await _almacen.leer(passwordLegadoKey);
    if (legado != null) {
      // La huella al cifrar hace de autenticación de este ingreso.
      await _boveda.escribir(legado);
      await _almacen.borrar(passwordLegadoKey);
      return CredencialHuella(usuario: usuario, password: legado);
    }

    final password = await _boveda.leer();
    if (password == null) return null;
    return CredencialHuella(usuario: usuario, password: password);
  }

  /// Pide la huella para cifrar. Lanza [HuellaCancelada] si el usuario cierra
  /// el diálogo; en ese caso no queda nada guardado.
  Future<void> guardar(String usuario, String password) async {
    await _boveda.escribir(password);
    await _almacen.escribir(usuarioKey, usuario);
    await _almacen.borrar(passwordLegadoKey);
  }

  Future<void> borrar() async {
    await _boveda.borrar();
    await _almacen.borrar(usuarioKey);
    await _almacen.borrar(passwordLegadoKey);
  }
}

class _BovedaBiometricStorage implements BovedaHuella {
  static const _nombre = 'inven365_huella_password'; // gitleaks:allow

  static const _prompt = PromptInfo(
    androidPromptInfo: AndroidPromptInfo(
      title: 'Ingresar con huella',
      subtitle: 'Confirma tu identidad',
      negativeButton: 'Cancelar',
      confirmationRequired: false,
    ),
    iosPromptInfo: IosPromptInfo(
      saveTitle: 'Confirma tu huella para entrar sin contraseña',
      accessTitle: 'Confirma tu identidad para ingresar',
    ),
  );

  Future<BiometricStorageFile> _archivo() => BiometricStorage().getStorage(
    _nombre,
    options: StorageFileInitOptions(
      authenticationRequired: true,
      androidBiometricOnly: true,
      darwinBiometricOnly: true,
    ),
    promptInfo: _prompt,
  );

  Future<T> _traducirCancelacion<T>(Future<T> Function() operacion) async {
    try {
      return await operacion();
    } on AuthException catch (e) {
      if (e.code == AuthExceptionCode.userCanceled ||
          e.code == AuthExceptionCode.canceled ||
          e.code == AuthExceptionCode.timeout) {
        throw const HuellaCancelada();
      }
      rethrow;
    }
  }

  @override
  Future<String?> leer() =>
      _traducirCancelacion(() async => (await _archivo()).read());

  @override
  Future<void> escribir(String valor) =>
      _traducirCancelacion(() async => (await _archivo()).write(valor));

  @override
  Future<void> borrar() async => (await _archivo()).delete();
}

class _AlmacenSecureStorage implements AlmacenSinHuella {
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> leer(String clave) => _storage.read(key: clave);

  @override
  Future<void> escribir(String clave, String valor) =>
      _storage.write(key: clave, value: valor);

  @override
  Future<void> borrar(String clave) => _storage.delete(key: clave);
}

final credencialesHuella = CredencialesHuella(
  _BovedaBiometricStorage(),
  _AlmacenSecureStorage(),
);
