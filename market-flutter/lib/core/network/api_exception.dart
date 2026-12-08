import 'package:dio/dio.dart';

/// Error normalizado — toda excepción que sale de [ApiClient] es esta, nunca
/// un [DioException] crudo, para que la capa de aplicación no dependa de Dio.
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.status,
    this.code,
    this.correlationId,
    this.isNetworkError = false,
    this.detalle,
  });

  final String message;
  final int? status;
  final String? code;
  final String? correlationId;
  final bool isNetworkError;

  /// Descripción técnica de la causa (tipo de error de Dio + excepción
  /// subyacente, p. ej. `connectionTimeout` o un `SocketException`) — para
  /// diagnosticar en campo, nunca para decidir lógica. No incluye cuerpo de
  /// request ni credenciales.
  final String? detalle;

  static const _maxDetalle = 300;

  static String _describir(DioException error) {
    final partes = <String>[error.type.name];
    final status = error.response?.statusCode;
    if (status != null) partes.add('HTTP $status');
    final causa = error.error;
    if (causa != null) {
      partes.add('${causa.runtimeType}: $causa');
    } else if (error.message != null && error.message!.isNotEmpty) {
      partes.add(error.message!);
    }
    final texto = partes.join(' · ').replaceAll(RegExp(r'\s+'), ' ');
    return texto.length <= _maxDetalle
        ? texto
        : '${texto.substring(0, _maxDetalle)}…';
  }

  bool get isUnauthorized => status == 401;

  /// Falla que probablemente se arregla sola al reintentar más tarde: sin red,
  /// backend reiniciándose o detrás de un proxy que aún no lo ve (502/503/504),
  /// timeout (408), rate limit (429) o sesión vencida que el refresh no pudo
  /// renovar en ese momento (401). La cola offline NO marca estos como error
  /// permanente: durante un despliegue todas las ventas quedaban "con error" y
  /// había que reintentarlas a mano una por una. Un 500 sí se marca (puede ser
  /// un bug del ítem y bloquearía la cola para siempre).
  bool get esTransitorio =>
      isNetworkError ||
      status == 401 ||
      status == 408 ||
      status == 429 ||
      status == 502 ||
      status == 503 ||
      status == 504;

  /// Conexión que se cortó DESPUÉS de abrirse — típicamente una conexión
  /// persistente que Android o la red móvil cerraron mientras la app estaba
  /// en segundo plano, reutilizada en la primera petición al volver. Dio solo
  /// traduce a `connectionError` los fallos al ABRIR la conexión; éstos le
  /// llegan como `unknown` con un `HttpException`/`SocketException` adentro
  /// ("Connection closed before full header was received", "Connection
  /// reset by peer"…) y antes se mostraban como "Ocurrió un error
  /// inesperado". Se detecta por nombre de tipo y texto para no importar
  /// `dart:io` (rompería el build web).
  static bool esConexionCortada(DioException error) {
    if (error.type != DioExceptionType.unknown || error.response != null) {
      return false;
    }
    final causa = error.error;
    if (causa == null) return false;
    final tipo = causa.runtimeType.toString();
    final texto = causa.toString().toLowerCase();
    return tipo.contains('HttpException') ||
        tipo.contains('SocketException') ||
        texto.contains('connection closed') ||
        texto.contains('connection reset') ||
        texto.contains('broken pipe');
  }

  factory ApiException.fromDioException(DioException error) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        esConexionCortada(error)) {
      return ApiException(
        message: 'No se pudo conectar con el servidor.',
        isNetworkError: true,
        detalle: _describir(error),
      );
    }
    final data = error.response?.data;
    if (data is Map<String, dynamic>) {
      return ApiException(
        message: data['message'] as String? ?? 'Ocurrió un error inesperado.',
        status: error.response?.statusCode,
        code: data['error'] as String?,
        correlationId: data['correlationId'] as String?,
        detalle: _describir(error),
      );
    }
    final status = error.response?.statusCode;
    return ApiException(
      message: _esProxySinBackend(status)
          ? mensajeServidorNoDisponible
          : 'Ocurrió un error inesperado.',
      status: status,
      detalle: _describir(error),
    );
  }

  static const mensajeServidorNoDisponible =
      'El servidor se está reiniciando o no está disponible. '
      'Intenta de nuevo en un momento.';

  /// 502/503/504 SIN cuerpo JSON del backend = respondió el proxy (Caddy)
  /// porque el backend no estaba escuchando — típicamente durante el
  /// minuto que tarda en arrancar tras un despliegue. Solo cambia el
  /// mensaje: `isNetworkError` queda en `false` a propósito para no alterar
  /// la lógica offline (cola de ventas/sync), que ya se decide por tipo de
  /// error de conexión.
  static bool _esProxySinBackend(int? status) =>
      status == 502 || status == 503 || status == 504;
}
