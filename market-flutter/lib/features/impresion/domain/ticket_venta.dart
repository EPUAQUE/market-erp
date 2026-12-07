import 'dart:typed_data';
import 'package:decimal/decimal.dart';
import '../../ventas/data/venta_api.dart';
import '../../ventas/domain/carrito.dart';
import 'escpos.dart';

/// Todo lo que va impreso en el ticket de una venta, armado en el cliente al
/// confirmar el cobro (el backend no tiene endpoint de ticket). [ventaId] es
/// `null` cuando la venta quedó en la cola offline y todavía no tiene número
/// de servidor.
class TicketVenta {
  const TicketVenta({
    required this.ventaId,
    required this.correlationId,
    required this.fecha,
    required this.lineas,
    required this.total,
    required this.metodo,
    this.desglose,
    this.montoRecibido,
    this.cambio,
    this.clienteNombre,
    this.clienteNit,
    this.atendio,
  });

  final int? ventaId;
  final String correlationId;
  final DateTime fecha;
  final List<LineaCarrito> lineas;
  final Decimal total;
  final MetodoPago metodo;
  final Map<MetodoPago, Decimal>? desglose;
  final Decimal? montoRecibido;
  final Decimal? cambio;
  final String? clienteNombre;
  final String? clienteNit;
  final String? atendio;
}

/// Textos fijos del ticket, configurables por dispositivo en la pantalla de
/// impresora (nombre del negocio, NIT, dirección, mensaje de pie).
class FormatoTicket {
  const FormatoTicket({
    this.encabezado = '',
    this.pie = '',
    this.columnas = 48,
  });

  final String encabezado;
  final String pie;
  final int columnas;
}

String formatoQuetzales(Decimal valor) => 'Q ${valor.toStringAsFixed(2)}';

/// "Artículos" del ticket: las unidades de los productos por unidad, más 1 por
/// cada línea vendida por peso (0.25 lb de tomate es un artículo, no 0.25).
int contarArticulos(List<LineaCarrito> lineas) => lineas.fold<int>(
  0,
  (acc, l) => acc + (l.permiteFraccion ? 1 : l.cantidad.toBigInt().toInt()),
);

String etiquetaMetodo(MetodoPago metodo) => switch (metodo) {
  MetodoPago.efectivo => 'Efectivo',
  MetodoPago.tarjeta => 'Tarjeta',
  MetodoPago.transferencia => 'Transferencia',
  MetodoPago.credito => 'Crédito',
  MetodoPago.mixto => 'Mixto',
};

String _dosDigitos(int n) => n.toString().padLeft(2, '0');

String _fechaHora(DateTime f) =>
    '${_dosDigitos(f.day)}/${_dosDigitos(f.month)}/${f.year} '
    '${_dosDigitos(f.hour)}:${_dosDigitos(f.minute)}';

Uint8List generarTicket(
  TicketVenta ticket,
  FormatoTicket formato, {
  bool reimpresion = false,
}) {
  final p = EscPos(columnas: formato.columnas);

  final encabezado = formato.encabezado.trim().split('\n');
  if (encabezado.first.isNotEmpty) {
    p.texto(
      encabezado.first,
      alineacion: Alineacion.centro,
      negrita: true,
      doble: true,
    );
    for (final linea in encabezado.skip(1)) {
      p.texto(linea, alineacion: Alineacion.centro);
    }
    p.avanzar();
  }

  p.texto('TICKET DE VENTA', alineacion: Alineacion.centro, negrita: true);
  if (reimpresion) {
    p.texto('*** REIMPRESIÓN ***', alineacion: Alineacion.centro);
  }
  p.texto(
    ticket.ventaId != null
        ? 'Venta No. ${ticket.ventaId}'
        : 'Venta pendiente de sincronizar\nRef. ${ticket.correlationId.substring(0, 8).toUpperCase()}',
    alineacion: Alineacion.centro,
  );
  p.texto(_fechaHora(ticket.fecha), alineacion: Alineacion.centro);
  p.separador();

  p.texto('Cliente: ${ticket.clienteNombre ?? 'Consumidor Final'}');
  p.texto('NIT: ${ticket.clienteNit ?? 'CF'}');
  if (ticket.atendio != null) p.texto('Atendió: ${ticket.atendio}');
  p.separador();

  for (final linea in ticket.lineas) {
    p.texto(linea.nombre);
    p.fila(
      '  ${linea.cantidadTexto} x ${formatoQuetzales(linea.precioUnitario)}',
      formatoQuetzales(linea.subtotal),
    );
  }
  p.separador();

  p.fila('Artículos', '${contarArticulos(ticket.lineas)}');
  p.texto(
    'TOTAL ${formatoQuetzales(ticket.total)}',
    alineacion: Alineacion.derecha,
    negrita: true,
    doble: true,
  );
  p.avanzar();

  p.fila('Forma de pago', etiquetaMetodo(ticket.metodo));
  final desglose = ticket.desglose;
  if (desglose != null) {
    for (final entrada in desglose.entries.where(
      (e) => e.value > Decimal.zero,
    )) {
      p.fila(
        '  ${etiquetaMetodo(entrada.key)}',
        formatoQuetzales(entrada.value),
      );
    }
  }
  if (ticket.montoRecibido != null) {
    p.fila('Recibido', formatoQuetzales(ticket.montoRecibido!));
  }
  if (ticket.cambio != null) {
    p.fila('Cambio', formatoQuetzales(ticket.cambio!), negrita: true);
  }
  p.separador();

  if (formato.pie.trim().isNotEmpty) {
    p.texto(formato.pie.trim(), alineacion: Alineacion.centro);
  }
  p.avanzar(4);
  p.cortar();
  return p.bytes;
}

/// Hoja corta para probar conexión, papel y página de códigos.
Uint8List generarPrueba(FormatoTicket formato) {
  final p = EscPos(columnas: formato.columnas);
  p.texto(
    'PRUEBA DE IMPRESIÓN',
    alineacion: Alineacion.centro,
    negrita: true,
    doble: true,
  );
  p.texto('Inven365 POS', alineacion: Alineacion.centro);
  p.separador();
  p.texto('Acentos: á é í ó ú ñ Ñ ¿? ¡!');
  p.fila('Izquierda', 'Derecha');
  p.separador('=');
  p.avanzar(4);
  p.cortar();
  return p.bytes;
}
