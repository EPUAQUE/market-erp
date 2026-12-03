import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Abre una imagen en pantalla completa con zoom: pellizcar para acercar
/// (hasta 5x), arrastrar para moverla y doble toque para alternar entre
/// 2.5x y el tamaño original. Recibe una URL ya resuelta
/// (`Environment.resolverImagenUrl`) o los bytes de una foto local que
/// todavía no se subió.
Future<void> mostrarImagenAmpliada(
  BuildContext context, {
  String? url,
  Uint8List? bytes,
  String? titulo,
}) {
  assert(url != null || bytes != null, 'Falta url o bytes');
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, _, _) =>
          _VisorImagen(url: url, bytes: bytes, titulo: titulo),
      transitionsBuilder: (_, animacion, _, hijo) =>
          FadeTransition(opacity: animacion, child: hijo),
    ),
  );
}

class _VisorImagen extends StatefulWidget {
  const _VisorImagen({this.url, this.bytes, this.titulo});

  final String? url;
  final Uint8List? bytes;
  final String? titulo;

  @override
  State<_VisorImagen> createState() => _VisorImagenState();
}

class _VisorImagenState extends State<_VisorImagen> {
  static const _zoomDobleToque = 2.5;

  final _controlador = TransformationController();
  TapDownDetails? _ultimoToque;

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  /// Doble toque: si está sin zoom, acerca centrado en el punto tocado; si
  /// ya tiene zoom, vuelve al tamaño original.
  void _alternarZoom() {
    final escalaActual = _controlador.value.getMaxScaleOnAxis();
    if (escalaActual > 1.01) {
      _controlador.value = Matrix4.identity();
      return;
    }
    final punto = _ultimoToque?.localPosition ?? Offset.zero;
    _controlador.value = Matrix4.identity()
      ..translateByDouble(
        -punto.dx * (_zoomDobleToque - 1),
        -punto.dy * (_zoomDobleToque - 1),
        0,
        1,
      )
      ..scaleByDouble(_zoomDobleToque, _zoomDobleToque, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    const error = Center(
      child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 64),
    );
    final imagen = widget.bytes != null
        ? Image.memory(widget.bytes!, fit: BoxFit.contain)
        : Image.network(
            widget.url!,
            fit: BoxFit.contain,
            loadingBuilder: (_, hijo, progreso) => progreso == null
                ? hijo
                : const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
            errorBuilder: (_, _, _) => error,
          );

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: widget.titulo == null
            ? null
            : Text(
                widget.titulo!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Cerrar',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: GestureDetector(
          onDoubleTapDown: (d) => _ultimoToque = d,
          onDoubleTap: _alternarZoom,
          child: InteractiveViewer(
            transformationController: _controlador,
            minScale: 1,
            maxScale: 5,
            child: SizedBox.expand(child: imagen),
          ),
        ),
      ),
    );
  }
}
