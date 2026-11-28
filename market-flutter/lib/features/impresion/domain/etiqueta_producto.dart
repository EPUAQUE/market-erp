import 'dart:typed_data';
import 'package:decimal/decimal.dart';
import 'escpos.dart';
import 'ticket_venta.dart';

/// Etiqueta de producto para pegar (artículos sin código de fábrica): nombre,
/// precio y código de barras EAN-13 escaneable por el POS.
class EtiquetaProducto {
  const EtiquetaProducto({
    required this.nombre,
    required this.codigoBarras,
    this.precio,
  });

  final String nombre;

  /// EAN-13 (13 dígitos) — típicamente un código interno "20…".
  final String codigoBarras;

  /// `null` si el producto aún no tiene precio en esta tienda: se omite.
  final Decimal? precio;
}

/// Solo códigos que la impresora puede dibujar como EAN-13.
bool esEan13Imprimible(String? codigo) =>
    codigo != null && RegExp(r'^\d{13}$').hasMatch(codigo);

/// [copias] etiquetas, cada una con corte parcial para despegarlas una a una
/// del rollo. Máximo 50 por envío para no vaciar el rollo por un error de
/// dedo.
Uint8List generarEtiquetas(
  EtiquetaProducto etiqueta,
  FormatoTicket formato, {
  int copias = 1,
}) {
  final total = copias.clamp(1, 50);
  final p = EscPos(columnas: formato.columnas);
  for (var i = 0; i < total; i++) {
    p.texto(etiqueta.nombre, alineacion: Alineacion.centro, negrita: true);
    final precio = etiqueta.precio;
    if (precio != null) {
      p.texto(
        formatoQuetzales(precio),
        alineacion: Alineacion.centro,
        negrita: true,
        doble: true,
      );
    }
    p.codigoBarrasEan13(etiqueta.codigoBarras);
    p.avanzar(3);
    p.cortar();
  }
  return p.bytes;
}
