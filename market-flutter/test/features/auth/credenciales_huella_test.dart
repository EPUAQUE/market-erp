import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/features/auth/data/biometria_prefs.dart';

/// La contraseña para entrar con huella vive cifrada con una llave que exige
/// la huella; la de versiones anteriores (sin atar) se migra y se borra.
void main() {
  late _BovedaFake boveda;
  late _AlmacenFake almacen;
  late CredencialesHuella credenciales;

  setUp(() {
    boveda = _BovedaFake();
    almacen = _AlmacenFake();
    credenciales = CredencialesHuella(boveda, almacen);
  });

  test(
    'guardar pone la contraseña en la bóveda, nunca en el almacén',
    () async {
      await credenciales.guardar('ana', 'secreta');

      expect(boveda.valor, 'secreta');
      expect(almacen.datos[CredencialesHuella.usuarioKey], 'ana');
      expect(almacen.datos.values, isNot(contains('secreta')));
    },
  );

  test('leer pide la huella y devuelve la credencial', () async {
    await credenciales.guardar('ana', 'secreta');

    final credencial = await credenciales.leer();

    expect(credencial?.usuario, 'ana');
    expect(credencial?.password, 'secreta');
    expect(boveda.lecturas, 1);
  });

  test('leerUsuario no pide la huella', () async {
    await credenciales.guardar('ana', 'secreta');

    expect(await credenciales.leerUsuario(), 'ana');
    expect(boveda.lecturas, 0);
  });

  test(
    'la contraseña de una versión anterior se migra a la bóveda y se borra',
    () async {
      almacen.datos[CredencialesHuella.usuarioKey] = 'ana';
      almacen.datos[CredencialesHuella.passwordLegadoKey] = 'vieja';

      final credencial = await credenciales.leer();

      expect(credencial?.password, 'vieja');
      expect(boveda.valor, 'vieja');
      expect(
        almacen.datos.containsKey(CredencialesHuella.passwordLegadoKey),
        isFalse,
      );
    },
  );

  test('si se cancela la migración, la contraseña vieja sigue ahí', () async {
    almacen.datos[CredencialesHuella.usuarioKey] = 'ana';
    almacen.datos[CredencialesHuella.passwordLegadoKey] = 'vieja';
    boveda.cancelar = true;

    await expectLater(credenciales.leer(), throwsA(isA<HuellaCancelada>()));
    expect(almacen.datos[CredencialesHuella.passwordLegadoKey], 'vieja');
  });

  test(
    'llave invalidada (huella nueva en el celular): no hay credencial',
    () async {
      await credenciales.guardar('ana', 'secreta');
      boveda.valor = null;

      expect(await credenciales.leer(), isNull);
    },
  );

  test('cancelar al activar no deja nada guardado', () async {
    boveda.cancelar = true;

    await expectLater(
      credenciales.guardar('ana', 'secreta'),
      throwsA(isA<HuellaCancelada>()),
    );
    expect(almacen.datos, isEmpty);
    expect(boveda.valor, isNull);
  });

  test('borrar quita todo, incluida la contraseña vieja', () async {
    await credenciales.guardar('ana', 'secreta');
    almacen.datos[CredencialesHuella.passwordLegadoKey] = 'vieja';

    await credenciales.borrar();

    expect(boveda.valor, isNull);
    expect(almacen.datos, isEmpty);
  });
}

class _BovedaFake implements BovedaHuella {
  String? valor;
  bool cancelar = false;
  int lecturas = 0;

  @override
  Future<String?> leer() async {
    lecturas++;
    if (cancelar) throw const HuellaCancelada();
    return valor;
  }

  @override
  Future<void> escribir(String nuevo) async {
    if (cancelar) throw const HuellaCancelada();
    valor = nuevo;
  }

  @override
  Future<void> borrar() async => valor = null;
}

class _AlmacenFake implements AlmacenSinHuella {
  final Map<String, String> datos = {};

  @override
  Future<String?> leer(String clave) async => datos[clave];

  @override
  Future<void> escribir(String clave, String valor) async =>
      datos[clave] = valor;

  @override
  Future<void> borrar(String clave) async => datos.remove(clave);
}
