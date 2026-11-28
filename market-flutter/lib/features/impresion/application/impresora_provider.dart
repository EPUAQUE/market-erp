import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/impresora_usb.dart';
import '../domain/etiqueta_producto.dart';
import '../domain/ticket_venta.dart';

const _vendorIdKey = 'inven365-impresora-vendor-id';
const _productIdKey = 'inven365-impresora-product-id';
const _nombreKey = 'inven365-impresora-nombre';
// Nombre de una clave de SharedPreferences, no un secreto — gitleaks la
// confunde con una API key por el sufijo "Key".
const _encabezadoKey = 'inven365-ticket-encabezado'; // gitleaks:allow
const _pieKey = 'inven365-ticket-pie';
const _automaticoKey = 'inven365-ticket-automatico';

const pieTicketPorDefecto =
    '¡Gracias por su compra!\nEste ticket no es factura.';

/// Configuración de impresora por dispositivo (cada tablet tiene su propia
/// impresora conectada), guardada en `SharedPreferences` — no en el backend.
class ConfigImpresora {
  const ConfigImpresora({
    this.vendorId,
    this.productId,
    this.nombre,
    this.encabezado = '',
    this.pie = pieTicketPorDefecto,
    this.imprimirAutomatico = true,
  });

  final int? vendorId;
  final int? productId;
  final String? nombre;
  final String encabezado;
  final String pie;
  final bool imprimirAutomatico;

  bool get tieneImpresora => vendorId != null && productId != null;

  FormatoTicket get formato => FormatoTicket(encabezado: encabezado, pie: pie);
}

class ConfigImpresoraNotifier extends AsyncNotifier<ConfigImpresora> {
  @override
  Future<ConfigImpresora> build() async {
    final prefs = await SharedPreferences.getInstance();
    return ConfigImpresora(
      vendorId: prefs.getInt(_vendorIdKey),
      productId: prefs.getInt(_productIdKey),
      nombre: prefs.getString(_nombreKey),
      encabezado: prefs.getString(_encabezadoKey) ?? '',
      pie: prefs.getString(_pieKey) ?? pieTicketPorDefecto,
      imprimirAutomatico: prefs.getBool(_automaticoKey) ?? true,
    );
  }

  Future<void> guardar({
    required ImpresoraUsb? impresora,
    required String encabezado,
    required String pie,
    required bool imprimirAutomatico,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (impresora == null) {
      await prefs.remove(_vendorIdKey);
      await prefs.remove(_productIdKey);
      await prefs.remove(_nombreKey);
    } else {
      await prefs.setInt(_vendorIdKey, impresora.vendorId);
      await prefs.setInt(_productIdKey, impresora.productId);
      await prefs.setString(_nombreKey, impresora.descripcion);
    }
    await prefs.setString(_encabezadoKey, encabezado);
    await prefs.setString(_pieKey, pie);
    await prefs.setBool(_automaticoKey, imprimirAutomatico);
    state = AsyncData(
      ConfigImpresora(
        vendorId: impresora?.vendorId,
        productId: impresora?.productId,
        nombre: impresora?.descripcion,
        encabezado: encabezado,
        pie: pie,
        imprimirAutomatico: imprimirAutomatico,
      ),
    );
  }
}

final configImpresoraProvider =
    AsyncNotifierProvider<ConfigImpresoraNotifier, ConfigImpresora>(
      ConfigImpresoraNotifier.new,
    );

final impresoraUsbApiProvider = Provider<ImpresoraUsbApi>(
  (ref) => const ImpresoraUsbApi(),
);

/// Último ticket emitido en esta sesión de la app — para "Reimprimir último
/// ticket" sin tener que reconstruir la venta desde el backend.
class UltimoTicketNotifier extends Notifier<TicketVenta?> {
  @override
  TicketVenta? build() => null;

  void registrar(TicketVenta ticket) => state = ticket;
}

final ultimoTicketProvider =
    NotifierProvider<UltimoTicketNotifier, TicketVenta?>(
      UltimoTicketNotifier.new,
    );

/// Lanza [ImpresoraUsbException] con un mensaje listo para mostrar si no hay
/// impresora configurada o si el envío falla — nunca afecta la venta, que
/// ya quedó registrada antes de llegar acá.
class ImpresionTickets {
  ImpresionTickets(this._ref);

  final Ref _ref;

  Future<void> imprimir(TicketVenta ticket, {bool reimpresion = false}) =>
      _enviar(
        (formato) => generarTicket(ticket, formato, reimpresion: reimpresion),
      );

  Future<void> imprimirPrueba() => _enviar(generarPrueba);

  Future<void> imprimirEtiquetas(EtiquetaProducto etiqueta, {int copias = 1}) =>
      _enviar((formato) => generarEtiquetas(etiqueta, formato, copias: copias));

  Future<void> _enviar(Uint8List Function(FormatoTicket) generar) async {
    final config = await _ref.read(configImpresoraProvider.future);
    if (!config.tieneImpresora) {
      throw const ImpresoraUsbException(
        'No hay impresora configurada. Configúrala en el menú Impresora.',
      );
    }
    await _ref
        .read(impresoraUsbApiProvider)
        .imprimir(
          vendorId: config.vendorId!,
          productId: config.productId!,
          bytes: generar(config.formato),
        );
  }
}

final impresionTicketsProvider = Provider<ImpresionTickets>(
  ImpresionTickets.new,
);
