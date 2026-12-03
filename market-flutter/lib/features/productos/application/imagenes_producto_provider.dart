import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/environment.dart';
import '../../../core/network/api_client.dart';
import '../../../shared/widgets/visor_imagen.dart';
import '../data/imagenes_producto_api.dart';

final imagenesProductoApiProvider = Provider<ImagenesProductoApi>(
  (ref) => ImagenesProductoApi(ApiClient.instance),
);

/// Galería completa del producto para el visor (principal primero). Si falla
/// (sin red), el visor se queda con la foto que ya mostraba.
Future<List<FotoVisor>> cargarGaleriaProducto(
  WidgetRef ref,
  int productoId,
) async {
  final galeria = await ref
      .read(imagenesProductoApiProvider)
      .listar(productoId);
  return [
    for (final imagen in galeria)
      if (Environment.resolverImagenUrl(imagen.url) case final url?)
        FotoVisor.url(url),
  ];
}
