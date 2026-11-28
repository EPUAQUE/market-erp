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

  factory ApiException.fromDioException(DioException error) {
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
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
