import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/features/ventas/domain/peso.dart';

Decimal d(String v) => Decimal.parse(v);

void main() {
  group('onzasALibras', () {
    test('conversiones exactas', () {
      expect(onzasALibras(d('16')), d('1'));
      expect(onzasALibras(d('8')), d('0.5'));
      expect(onzasALibras(d('4')), d('0.25'));
      expect(onzasALibras(d('1')), d('0.0625'));
    });

    test('redondea a 4 decimales', () {
      // 3 oz = 0.1875 exacto; 5.5 oz = 0.34375 → 0.3438
      expect(onzasALibras(d('3')), d('0.1875'));
      expect(onzasALibras(d('5.5')), d('0.3438'));
    });
  });

  test('librasAOnzas', () {
    expect(librasAOnzas(d('0.25')), d('4'));
    expect(librasAOnzas(d('1.5')), d('24'));
  });

  group('formatearCantidad', () {
    test('por peso agrega la unidad', () {
      expect(
        formatearCantidad(
          d('0.25'),
          permiteFraccion: true,
          unidadAbreviacion: 'lb',
        ),
        '0.25 lb',
      );
    });

    test('por unidad solo el número', () {
      expect(formatearCantidad(d('3')), '3');
      expect(formatearCantidad(d('3'), unidadAbreviacion: 'u'), '3');
    });
  });

  group('parsearCantidadPeso', () {
    test('acepta punto, coma y punto inicial', () {
      expect(parsearCantidadPeso('0.5'), d('0.5'));
      expect(parsearCantidadPeso('1,25'), d('1.25'));
      expect(parsearCantidadPeso('.75'), d('0.75'));
      expect(parsearCantidadPeso(' 2 '), d('2'));
    });

    test('rechaza vacío, cero, negativos y basura', () {
      expect(parsearCantidadPeso(''), isNull);
      expect(parsearCantidadPeso('0'), isNull);
      expect(parsearCantidadPeso('-1'), isNull);
      expect(parsearCantidadPeso('abc'), isNull);
      expect(parsearCantidadPeso('1.2.3'), isNull);
    });

    test('rechaza demasiados decimales', () {
      expect(parsearCantidadPeso('0.1234567'), isNull);
    });
  });
}
