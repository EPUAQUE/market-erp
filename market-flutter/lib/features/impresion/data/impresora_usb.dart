import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Impresora USB detectada por el canal nativo (`ImpresoraUsbChannel.kt`).
/// Se identifica por vendorId+productId — el `deviceName` de Android cambia
/// cada vez que se reconecta el cable.
class ImpresoraUsb {
  const ImpresoraUsb({
    required this.vendorId,
    required this.productId,
    required this.nombre,
    this.fabricante,
    this.esImpresora = false,
  });

  factory ImpresoraUsb.fromMap(Map<dynamic, dynamic> map) => ImpresoraUsb(
    vendorId: map['vendorId'] as int,
    productId: map['productId'] as int,
    nombre: map['nombre'] as String? ?? 'Dispositivo USB',
    fabricante: map['fabricante'] as String?,
    esImpresora: map['esImpresora'] as bool? ?? false,
  );

  final int vendorId;
  final int productId;
  final String nombre;
  final String? fabricante;

  /// `true` si expone la clase USB de impresora (7). Algunas térmicas
  /// genéricas se anuncian como clase "vendor" y aun así imprimen.
  final bool esImpresora;

  @override
  bool operator ==(Object other) =>
      other is ImpresoraUsb &&
      other.vendorId == vendorId &&
      other.productId == productId;

  @override
  int get hashCode => Object.hash(vendorId, productId);

  String get descripcion => [
    if (fabricante != null && fabricante!.isNotEmpty) fabricante!,
    nombre,
  ].join(' · ');
}

class ImpresoraUsbException implements Exception {
  const ImpresoraUsbException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// La impresión USB directa solo existe en Android (OTG). En web/escritorio
/// el POS sigue funcionando, simplemente sin ticket.
bool get impresionUsbSoportada =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

class ImpresoraUsbApi {
  const ImpresoraUsbApi();

  static const _canal = MethodChannel('inven365/impresora_usb');

  Future<List<ImpresoraUsb>> listar() async {
    if (!impresionUsbSoportada) return const [];
    final lista = await _canal.invokeListMethod<Map<dynamic, dynamic>>(
      'listar',
    );
    return (lista ?? const []).map(ImpresoraUsb.fromMap).toList();
  }

  Future<void> imprimir({
    required int vendorId,
    required int productId,
    required Uint8List bytes,
  }) async {
    if (!impresionUsbSoportada) {
      throw const ImpresoraUsbException(
        'La impresión USB solo está disponible en la tablet Android.',
      );
    }
    try {
      await _canal.invokeMethod<void>('imprimir', {
        'vendorId': vendorId,
        'productId': productId,
        'bytes': bytes,
      });
    } on PlatformException catch (e) {
      throw ImpresoraUsbException(e.message ?? 'No se pudo imprimir.');
    }
  }
}
