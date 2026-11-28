import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/core/network/api_exception.dart';

DioException _dioError({
  DioExceptionType type = DioExceptionType.badResponse,
  int? statusCode,
  dynamic data,
}) {
  final requestOptions = RequestOptions(path: '/api/v1/ventas');
  return DioException(
    requestOptions: requestOptions,
    type: type,
    response: statusCode == null
        ? null
        : Response(
            requestOptions: requestOptions,
            statusCode: statusCode,
            data: data,
          ),
  );
}

void main() {
  group('ApiException.fromDioException — clasificación de red', () {
    for (final type in [
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
    ]) {
      test('$type se marca como isNetworkError, sin status', () {
        final excepcion = ApiException.fromDioException(_dioError(type: type));
        expect(excepcion.isNetworkError, isTrue);
        expect(excepcion.status, isNull);
        expect(excepcion.message, 'No se pudo conectar con el servidor.');
      });
    }

    test('sendTimeout no se clasifica como error de red', () {
      final excepcion = ApiException.fromDioException(
        _dioError(type: DioExceptionType.sendTimeout),
      );
      expect(excepcion.isNetworkError, isFalse);
    });
  });

  group('ApiException.fromDioException — respuesta del backend', () {
    test('usa message/error/correlationId del cuerpo cuando es un Map', () {
      final excepcion = ApiException.fromDioException(
        _dioError(
          statusCode: 409,
          data: {
            'message': 'La cuenta ya está cobrada.',
            'error': 'ESTADO_CUENTA_POR_COBRAR_INVALIDO',
            'correlationId': 'corr-123',
          },
        ),
      );
      expect(excepcion.message, 'La cuenta ya está cobrada.');
      expect(excepcion.status, 409);
      expect(excepcion.code, 'ESTADO_CUENTA_POR_COBRAR_INVALIDO');
      expect(excepcion.correlationId, 'corr-123');
      expect(excepcion.isNetworkError, isFalse);
    });

    test('cae a un mensaje genérico cuando el cuerpo no es un Map', () {
      final excepcion = ApiException.fromDioException(
        _dioError(statusCode: 500, data: 'texto plano'),
      );
      expect(excepcion.message, 'Ocurrió un error inesperado.');
      expect(excepcion.status, 500);
      expect(excepcion.code, isNull);
    });

    for (final status in [502, 503, 504]) {
      test('$status sin JSON (proxy sin backend) avisa que el servidor no está '
          'disponible, sin marcarlo como error de red', () {
        final excepcion = ApiException.fromDioException(
          _dioError(statusCode: status, data: ''),
        );
        expect(excepcion.message, ApiException.mensajeServidorNoDisponible);
        expect(excepcion.status, status);
        expect(excepcion.isNetworkError, isFalse);
      });
    }

    test('503 con JSON del backend respeta el mensaje del backend', () {
      final excepcion = ApiException.fromDioException(
        _dioError(statusCode: 503, data: {'message': 'Mantenimiento.'}),
      );
      expect(excepcion.message, 'Mantenimiento.');
    });

    test('cae a un mensaje genérico cuando no hay response en absoluto', () {
      final excepcion = ApiException.fromDioException(_dioError());
      expect(excepcion.message, 'Ocurrió un error inesperado.');
      expect(excepcion.status, isNull);
    });
  });

  group('ApiException.detalle', () {
    test('incluye el tipo de error y la excepción subyacente', () {
      final excepcion = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/api/v1/auth/login'),
          type: DioExceptionType.connectionError,
          error: const SocketException('Connection refused'),
        ),
      );
      expect(excepcion.detalle, contains('connectionError'));
      expect(excepcion.detalle, contains('Connection refused'));
    });

    test('incluye el status HTTP cuando hubo respuesta', () {
      final excepcion = ApiException.fromDioException(
        _dioError(statusCode: 502, data: 'Bad Gateway'),
      );
      expect(excepcion.detalle, contains('badResponse'));
      expect(excepcion.detalle, contains('HTTP 502'));
    });

    test('se recorta a 300 caracteres', () {
      final excepcion = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.unknown,
          error: 'x' * 1000,
        ),
      );
      expect(excepcion.detalle!.length, lessThanOrEqualTo(301));
    });
  });

  group('conexión cortada después de abrirse', () {
    DioException cortada(Object causa) => DioException(
      requestOptions: RequestOptions(path: '/api/v1/productos'),
      type: DioExceptionType.unknown,
      error: causa,
    );

    test('HttpException "Connection closed" se trata como error de red', () {
      final e = cortada(
        const HttpException(
          'Connection closed before full header was received',
        ),
      );
      expect(ApiException.esConexionCortada(e), isTrue);
      final excepcion = ApiException.fromDioException(e);
      expect(excepcion.isNetworkError, isTrue);
      expect(excepcion.message, 'No se pudo conectar con el servidor.');
    });

    test('SocketException "Connection reset by peer" también', () {
      expect(
        ApiException.esConexionCortada(
          cortada(const SocketException('Connection reset by peer')),
        ),
        isTrue,
      );
    });

    test('un unknown cualquiera (p. ej. error de parseo) NO', () {
      expect(
        ApiException.esConexionCortada(cortada(const FormatException('x'))),
        isFalse,
      );
      expect(
        ApiException.fromDioException(
          cortada(const FormatException('x')),
        ).isNetworkError,
        isFalse,
      );
    });
  });

  group('isUnauthorized', () {
    test('es true solo con status 401', () {
      expect(ApiException(message: 'x', status: 401).isUnauthorized, isTrue);
      expect(ApiException(message: 'x', status: 403).isUnauthorized, isFalse);
      expect(ApiException(message: 'x').isUnauthorized, isFalse);
    });
  });
}
