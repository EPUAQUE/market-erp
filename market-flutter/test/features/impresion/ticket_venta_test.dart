import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/features/impresion/domain/escpos.dart';
import 'package:market_pos/features/impresion/domain/ticket_venta.dart';
import 'package:market_pos/features/ventas/data/venta_api.dart';
import 'package:market_pos/features/ventas/domain/carrito.dart';

/// Texto imprimible del ticket (descarta los bytes de comando ESC/GS y sus
/// argumentos) para poder asertar sobre el contenido.
String _textoPlano(List<int> bytes) {
  final salida = StringBuffer();
  var i = 0;
  while (i < bytes.length) {
    final b = bytes[i];
    if (b == 0x1B || b == 0x1D) {
      final comando = bytes[i + 1];
      // GS V lleva 2 argumentos; el resto de comandos usados, 1 (ESC @: 0).
      i += comando == 0x40 ? 2 : (b == 0x1D && comando == 0x56 ? 4 : 3);
      continue;
    }
    salida.writeCharCode(b);
    i++;
  }
  return salida.toString();
}

void main() {
  group('codificarPc850', () {
    test('mapea tildes, ñ y signos del español', () {
      expect(codificarPc850('áéíóúñÑ¿¡'), [
        0xA0,
        0x82,
        0xA1,
        0xA2,
        0xA3,
        0xA4,
        0xA5,
        0xA8,
        0xAD,
      ]);
    });

    test('reemplaza lo que no existe en la página de códigos', () {
      expect(codificarPc850('à€'), [0x61, 0x3F]);
    });
  });

  test('envolver corta en espacios sin pasar el ancho', () {
    final lineas = envolver('Agua pura embotellada de 600 ml marca local', 16);
    expect(lineas.every((l) => l.length <= 16), isTrue);
    expect(lineas.join(' '), 'Agua pura embotellada de 600 ml marca local');
  });

  test('fila alinea la derecha al borde de 48 columnas', () {
    final p = EscPos();
    p.fila('Total', 'Q 25.00');
    final texto = _textoPlano(p.bytes);
    final linea = texto.split('\n').first;
    expect(linea.length, 48);
    expect(linea.startsWith('Total'), isTrue);
    expect(linea.endsWith('Q 25.00'), isTrue);
  });

  test('ticket de venta en efectivo trae líneas, total, cambio y corte', () {
    final ticket = TicketVenta(
      ventaId: 42,
      correlationId: 'abcdef12-0000',
      fecha: DateTime(2026, 10, 27, 9, 5),
      lineas: [
        LineaCarrito(
          productoId: 1,
          nombre: 'Coca Cola 600ml',
          precioUnitario: Decimal.parse('8.5'),
          cantidad: Decimal.fromInt(2),
        ),
      ],
      total: Decimal.parse('17'),
      metodo: MetodoPago.efectivo,
      montoRecibido: Decimal.parse('20'),
      cambio: Decimal.parse('3'),
      atendio: 'cajero_qa',
    );
    final bytes = generarTicket(
      ticket,
      const FormatoTicket(encabezado: 'Tienda Demo\nNIT 123', pie: 'Gracias'),
    );
    final texto = _textoPlano(bytes);

    expect(texto, contains('Tienda Demo'));
    expect(texto, contains('Venta No. 42'));
    expect(texto, contains('27/10/2026 09:05'));
    expect(texto, contains('Consumidor Final'));
    expect(texto, contains('Coca Cola 600ml'));
    expect(texto, contains('2 x Q 8.50'));
    expect(texto, contains('Q 17.00'));
    expect(texto, contains('Recibido'));
    expect(texto, contains('Q 3.00'));
    expect(texto, contains('Gracias'));
    expect(bytes.sublist(bytes.length - 4), [0x1D, 0x56, 0x42, 0x03]);
  });

  test('venta offline sin id muestra la referencia local', () {
    final ticket = TicketVenta(
      ventaId: null,
      correlationId: 'abcdef12-3456',
      fecha: DateTime(2026, 10, 27),
      lineas: const [],
      total: Decimal.zero,
      metodo: MetodoPago.tarjeta,
    );
    final texto = _textoPlano(
      generarTicket(ticket, const FormatoTicket(), reimpresion: true),
    );
    expect(texto, contains('pendiente de sincronizar'));
    expect(texto, contains('Ref. ABCDEF12'));
    expect(texto, contains('REIMPRESI'));
  });

  test('venta por peso: muestra libras y cuenta 1 artículo por línea', () {
    final lineas = [
      LineaCarrito(
        productoId: 1,
        nombre: 'Tomate',
        precioUnitario: Decimal.parse('7.25'),
        cantidad: Decimal.parse('0.25'),
        permiteFraccion: true,
        unidadAbreviacion: 'lb',
      ),
      LineaCarrito(
        productoId: 2,
        nombre: 'Coca Cola 600ml',
        precioUnitario: Decimal.parse('8.5'),
        cantidad: Decimal.fromInt(2),
      ),
    ];
    expect(contarArticulos(lineas), 3);
    final ticket = TicketVenta(
      ventaId: 7,
      correlationId: 'abcdef12-0000',
      fecha: DateTime(2026, 12, 7),
      lineas: lineas,
      total: Decimal.parse('18.81'),
      metodo: MetodoPago.efectivo,
    );
    final texto = _textoPlano(generarTicket(ticket, const FormatoTicket()));
    expect(texto, contains('0.25 lb x Q 7.25'));
    expect(texto, contains('Q 1.81'));
  });
}
