import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Una foto para el visor: URL ya resuelta (`Environment.resolverImagenUrl`)
/// o los bytes de una foto local que todavía no se subió.
class FotoVisor {
  const FotoVisor.url(String this.url) : bytes = null;
  const FotoVisor.bytes(Uint8List this.bytes) : url = null;

  final String? url;
  final Uint8List? bytes;
}

/// Abre UNA imagen en pantalla completa con zoom — atajo de [mostrarGaleria].
Future<void> mostrarImagenAmpliada(
  BuildContext context, {
  String? url,
  Uint8List? bytes,
  String? titulo,
}) {
  assert(url != null || bytes != null, 'Falta url o bytes');
  return mostrarGaleria(
    context,
    fotos: [bytes != null ? FotoVisor.bytes(bytes) : FotoVisor.url(url!)],
    titulo: titulo,
  );
}

/// Galería en pantalla completa: deslizar para cambiar de foto; en cada foto,
/// pellizcar para acercar (hasta 5x), arrastrar para moverla y doble toque
/// para alternar entre 2.5x y el tamaño original. Con zoom activo no se
/// desliza de foto (el arrastre mueve la imagen).
///
/// [cargarGaleria]: si se pasa, el visor abre al instante con [fotos] (p. ej.
/// solo la principal, que ya está en caché) y las reemplaza cuando llegue la
/// galería completa del servidor. Si falla (sin red), se queda con [fotos].
Future<void> mostrarGaleria(
  BuildContext context, {
  required List<FotoVisor> fotos,
  int inicial = 0,
  String? titulo,
  Future<List<FotoVisor>>? cargarGaleria,
}) {
  assert(fotos.isNotEmpty, 'La galería necesita al menos una foto');
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, _, _) => _VisorGaleria(
        fotos: fotos,
        inicial: inicial,
        titulo: titulo,
        cargarGaleria: cargarGaleria,
      ),
      transitionsBuilder: (_, animacion, _, hijo) =>
          FadeTransition(opacity: animacion, child: hijo),
    ),
  );
}

class _VisorGaleria extends StatefulWidget {
  const _VisorGaleria({
    required this.fotos,
    required this.inicial,
    this.titulo,
    this.cargarGaleria,
  });

  final List<FotoVisor> fotos;
  final int inicial;
  final String? titulo;
  final Future<List<FotoVisor>>? cargarGaleria;

  @override
  State<_VisorGaleria> createState() => _VisorGaleriaState();
}

class _VisorGaleriaState extends State<_VisorGaleria> {
  late List<FotoVisor> _fotos = widget.fotos;
  late int _actual = widget.inicial.clamp(0, widget.fotos.length - 1);
  late final _paginas = PageController(initialPage: _actual);
  bool _conZoom = false;

  @override
  void initState() {
    super.initState();
    widget.cargarGaleria?.then((completa) {
      if (!mounted || completa.isEmpty) return;
      setState(() {
        _fotos = completa;
        _actual = _actual.clamp(0, completa.length - 1);
      });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final varias = _fotos.length > 1;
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
        actions: [
          if (varias)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text('${_actual + 1} / ${_fotos.length}')),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _paginas,
                physics: _conZoom
                    ? const NeverScrollableScrollPhysics()
                    : const PageScrollPhysics(),
                itemCount: _fotos.length,
                onPageChanged: (i) => setState(() {
                  _actual = i;
                  _conZoom = false;
                }),
                itemBuilder: (_, i) => _PaginaZoom(
                  // La clave incluye la foto, no solo la posición: si la lista se
                  // reemplaza (llega la galería completa), la página i con otra
                  // foto arranca sin el zoom que tenía la anterior.
                  key: ValueKey((
                    i,
                    _fotos[i].url ?? identityHashCode(_fotos[i].bytes),
                  )),
                  foto: _fotos[i],
                  alCambiarZoom: (activo) {
                    if (activo != _conZoom) setState(() => _conZoom = activo);
                  },
                ),
              ),
            ),
            if (varias)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _fotos.length; i++)
                      Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == _actual ? Colors.white : Colors.white38,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Una foto con su propio zoom. Avisa a la galería cuando entra o sale del
/// zoom para bloquear/liberar el deslizamiento entre fotos.
class _PaginaZoom extends StatefulWidget {
  const _PaginaZoom({
    super.key,
    required this.foto,
    required this.alCambiarZoom,
  });

  final FotoVisor foto;
  final ValueChanged<bool> alCambiarZoom;

  @override
  State<_PaginaZoom> createState() => _PaginaZoomState();
}

class _PaginaZoomState extends State<_PaginaZoom> {
  static const _zoomDobleToque = 2.5;

  final _controlador = TransformationController();
  TapDownDetails? _ultimoToque;

  @override
  void initState() {
    super.initState();
    _controlador.addListener(_avisarZoom);
  }

  @override
  void dispose() {
    _controlador
      ..removeListener(_avisarZoom)
      ..dispose();
    super.dispose();
  }

  void _avisarZoom() =>
      widget.alCambiarZoom(_controlador.value.getMaxScaleOnAxis() > 1.01);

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
    final foto = widget.foto;
    final imagen = foto.bytes != null
        ? Image.memory(foto.bytes!, fit: BoxFit.contain)
        : Image.network(
            foto.url!,
            fit: BoxFit.contain,
            loadingBuilder: (_, hijo, progreso) => progreso == null
                ? hijo
                : const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
            errorBuilder: (_, _, _) => error,
          );
    return GestureDetector(
      onDoubleTapDown: (d) => _ultimoToque = d,
      onDoubleTap: _alternarZoom,
      child: InteractiveViewer(
        transformationController: _controlador,
        minScale: 1,
        maxScale: 5,
        child: SizedBox.expand(child: imagen),
      ),
    );
  }
}
