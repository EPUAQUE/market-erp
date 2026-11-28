import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/core/network/api_client.dart';
import 'package:market_pos/core/network/api_exception.dart';

/// Adaptador falso: las primeras [cortes] peticiones fallan como una conexión
/// persistente que el sistema cerró en segundo plano; las siguientes
/// responden 200 con JSON.
class _AdaptadorConexionCortada implements HttpClientAdapter {
  _AdaptadorConexionCortada({required this.cortes});

  int cortes;
  final metodos = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    metodos.add(options.method);
    if (cortes > 0) {
      cortes--;
      throw const HttpException(
        'Connection closed before full header was received',
      );
    }
    return ResponseBody.fromString(
      jsonEncode({'ok': true}),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late HttpClientAdapter original;
  late _AdaptadorConexionCortada adaptador;
  final interceptoresQuitados = <Interceptor>[];

  setUp(() {
    final dio = ApiClient.instance.dio;
    original = dio.httpClientAdapter;
    // El CookieManager nativo usa flutter_secure_storage, que no existe en
    // la VM de tests: fallaría antes de llegar al adaptador falso.
    final cookies = dio.interceptors
        .where((i) => i.runtimeType.toString() == 'CookieManager')
        .toList();
    interceptoresQuitados
      ..clear()
      ..addAll(cookies);
    dio.interceptors.removeWhere(cookies.contains);
  });

  tearDown(() {
    final dio = ApiClient.instance.dio;
    dio.httpClientAdapter = original;
    dio.interceptors.insertAll(0, interceptoresQuitados);
  });

  test('GET con conexión cortada se reintenta una vez y funciona', () async {
    adaptador = _AdaptadorConexionCortada(cortes: 1);
    ApiClient.instance.dio.httpClientAdapter = adaptador;

    final r = await ApiClient.instance.get<Map<String, dynamic>>(
      '/api/v1/productos/alta-rapida/consulta',
      parser: (d) => d as Map<String, dynamic>,
    );

    expect(r['ok'], isTrue);
    expect(adaptador.metodos, ['GET', 'GET']);
  });

  test(
    'si el reintento también falla, error de red (no "inesperado")',
    () async {
      adaptador = _AdaptadorConexionCortada(cortes: 5);
      ApiClient.instance.dio.httpClientAdapter = adaptador;

      await expectLater(
        ApiClient.instance.get<Object?>('/api/v1/x', parser: (d) => d),
        throwsA(
          isA<ApiException>().having((e) => e.isNetworkError, 'red', isTrue),
        ),
      );
      expect(adaptador.metodos, hasLength(2)); // original + 1 reintento
    },
  );

  test('POST NO se reintenta (podría duplicar un alta)', () async {
    adaptador = _AdaptadorConexionCortada(cortes: 1);
    ApiClient.instance.dio.httpClientAdapter = adaptador;

    await expectLater(
      ApiClient.instance.post<Object?>('/api/v1/x', data: {}, parser: (d) => d),
      throwsA(isA<ApiException>()),
    );
    expect(adaptador.metodos, ['POST']);
  });
}
