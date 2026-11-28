import 'dart:typed_data';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/features/impresion/domain/escpos.dart';
import 'package:market_pos/features/impresion/domain/etiqueta_producto.dart';
import 'package:market_pos/features/impresion/domain/ticket_venta.dart';

/// Posiciones donde aparece la secuencia [patron] dentro de [bytes].
List<int> _buscar(Uint8List bytes, List<int> patron) {
  final res = <int>[];
  for (var i = 0; i <= bytes.length - patron.length; i++) {
    var ok = true;
    for (var j = 0; j < patron.length; j++) {
      if (bytes[i + j] != patron[j]) {
        ok = false;
        break;
      }
    }
    if (ok) res.add(i);
  }
  return res;
}

void main() {
  group('EscPos.codigoBarrasEan13', () {
    test('envía GS k 67 con los 12 primeros dígitos', () {
      final p = EscPos()..codigoBarrasEan13('2000000000015');
      final comando = [0x1D, 0x6B, 0x43, 12, ...'200000000001'.codeUnits];
      expect(_buscar(p.bytes, comando), hasLength(1));
      // Dígitos legibles debajo (GS H 2).
      expect(_buscar(p.bytes, [0x1D, 0x48, 0x02]), hasLength(1));
    });

    test('rechaza códigos que no son EAN-13', () {
      expect(() => EscPos().codigoBarrasEan13('ABC'), throwsArgumentError);
      expect(() => EscPos().codigoBarrasEan13('12345'), throwsArgumentError);
    });
  });

  group('generarEtiquetas', () {
    const formato = FormatoTicket();

    test('una etiqueta por copia, cada una con su corte', () {
      final bytes = generarEtiquetas(
        EtiquetaProducto(
          nombre: 'Pelota plástica',
          codigoBarras: '2000000000015',
          precio: Decimal.parse('15'),
        ),
        formato,
        copias: 3,
      );
      expect(_buscar(bytes, [0x1D, 0x6B, 0x43]), hasLength(3));
      expect(_buscar(bytes, [0x1D, 0x56, 0x42]), hasLength(3));
      expect(_buscar(bytes, 'Q 15.00'.codeUnits), hasLength(3));
    });

    test('limita a 50 copias y sin precio no imprime precio', () {
      final bytes = generarEtiquetas(
        const EtiquetaProducto(nombre: 'Pan', codigoBarras: '2000000000022'),
        formato,
        copias: 500,
      );
      expect(_buscar(bytes, [0x1D, 0x6B, 0x43]), hasLength(50));
      expect(_buscar(bytes, 'Q '.codeUnits), isEmpty);
    });
  });

  test('esEan13Imprimible', () {
    expect(esEan13Imprimible('2000000000015'), isTrue);
    expect(esEan13Imprimible('7406359000983'), isTrue);
    expect(esEan13Imprimible('081531100711'), isFalse); // UPC-A, 12 dígitos
    expect(esEan13Imprimible(null), isFalse);
  });
}
