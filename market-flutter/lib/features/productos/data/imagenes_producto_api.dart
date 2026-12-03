import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';

/// Una foto de la galería del producto. La principal (`producto.imagenUrl`,
/// la del POS y el catálogo offline) va primero con `principal == true` e
/// `id == null`; las adicionales traen su id.
class ImagenProducto {
  const ImagenProducto({this.id, required this.url, required this.principal});

  factory ImagenProducto.fromJson(Map<String, dynamic> json) => ImagenProducto(
    id: json['id'] as int?,
    url: json['url'] as String,
    principal: json['principal'] as bool? ?? false,
  );

  final int? id;
  final String url;
  final bool principal;
}

/// Máximo de fotos por producto, principal incluida (igual que el backend,
/// `ProductoImagenService.MAX_IMAGENES`).
const maxFotosPorProducto = 6;

/// `GET/POST/DELETE /productos/{id}/imagenes`. Cada operación devuelve la
/// galería completa resultante, principal primero. Leer exige
/// `PRODUCTOS_VER`; modificar, `PRODUCTOS_EDITAR`.
class ImagenesProductoApi {
  ImagenesProductoApi(this._client);

  final ApiClient _client;

  String _ruta(int productoId) => '/api/v1/productos/$productoId/imagenes';

  Future<List<ImagenProducto>> listar(int productoId) =>
      _client.get(_ruta(productoId), parser: _galeria);

  /// Sin foto principal, la nueva pasa a serlo; si no, se agrega al final.
  /// El backend rechaza más de [maxFotosPorProducto] (400 IMAGEN_INVALIDA).
  Future<List<ImagenProducto>> agregar({
    required int productoId,
    required Uint8List bytes,
    required String nombreArchivo,
  }) {
    final extension = nombreArchivo.split('.').last.toLowerCase();
    final subtipo = switch (extension) {
      'png' => 'png',
      'webp' => 'webp',
      _ => 'jpeg',
    };
    return _client.post(
      _ruta(productoId),
      data: FormData.fromMap({
        'archivo': MultipartFile.fromBytes(
          bytes,
          filename: nombreArchivo,
          contentType: DioMediaType('image', subtipo),
        ),
      }),
      parser: _galeria,
    );
  }

  /// Quita una foto. La principal se identifica por `imagen.principal`
  /// (no tiene id); al quitarla, la primera adicional pasa a ser principal.
  Future<List<ImagenProducto>> eliminar(int productoId, ImagenProducto imagen) {
    final destino = imagen.principal
        ? '${_ruta(productoId)}/principal'
        : '${_ruta(productoId)}/${imagen.id}';
    return _client.delete(destino, parser: _galeria);
  }

  Future<List<ImagenProducto>> hacerPrincipal(int productoId, int imagenId) =>
      _client.post(
        '${_ruta(productoId)}/$imagenId/principal',
        parser: _galeria,
      );

  static List<ImagenProducto> _galeria(dynamic data) => (data as List<dynamic>)
      .map((j) => ImagenProducto.fromJson(j as Map<String, dynamic>))
      .toList();
}
