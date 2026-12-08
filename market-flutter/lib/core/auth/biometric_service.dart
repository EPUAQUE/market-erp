import 'package:biometric_storage/biometric_storage.dart';
import 'package:flutter/foundation.dart';

/// Si el dispositivo puede guardar la contraseña atada a la huella (sensor
/// presente y al menos una huella registrada). El guardado y la lectura en sí
/// viven en `features/auth/data/biometria_prefs.dart`: ahí la propia huella
/// descifra la contraseña, no hay un "autenticar" aparte que se pueda saltar.
/// Sin soporte en web (el plugin solo usaría localStorage, sin cifrado).
class BiometricService {
  BiometricService._();
  static final BiometricService instance = BiometricService._();

  Future<bool> disponible() async {
    if (kIsWeb) return false;
    try {
      final respuesta = await BiometricStorage().canAuthenticate();
      return respuesta == CanAuthenticateResponse.success;
    } catch (_) {
      return false;
    }
  }
}
