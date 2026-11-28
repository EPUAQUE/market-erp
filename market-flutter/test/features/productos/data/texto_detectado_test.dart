import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/features/productos/data/texto_detectado.dart';

void main() {
  group('ordenarTextoDetectado', () {
    test('ordena de letra más grande a más chica', () {
      final r = ordenarTextoDetectado(const [
        LineaDetectada('Ingredientes: harina, sal', 12),
        LineaDetectada('GALLINA PICANTE', 80),
        LineaDetectada('70g', 30),
        LineaDetectada('Han RAn', 45),
      ]);
      expect(r, [
        'GALLINA PICANTE',
        'Han RAn',
        '70g',
        'Ingredientes: harina, sal',
      ]);
    });

    test('descarta ruido y repetidas, y normaliza espacios', () {
      final r = ordenarTextoDetectado(const [
        LineaDetectada('  Coca   Cola ', 50),
        LineaDetectada('COCA COLA', 40),
        LineaDetectada('®', 60),
        LineaDetectada('---', 55),
        LineaDetectada('x', 70),
      ]);
      expect(r, ['Coca Cola']);
    });

    test('respeta el máximo', () {
      final lineas = [
        for (var i = 0; i < 20; i++) LineaDetectada('Linea $i', i.toDouble()),
      ];
      expect(ordenarTextoDetectado(lineas, maximo: 5), hasLength(5));
    });
  });

  group('capitalizarSiMayusculas', () {
    test('convierte texto en mayúsculas a formato título', () {
      expect(capitalizarSiMayusculas('GALLINA PICANTE'), 'Gallina Picante');
      expect(capitalizarSiMayusculas('AGUA PURA 600ML'), 'Agua Pura 600ml');
      expect(capitalizarSiMayusculas('GALLETAS MARÍA'), 'Galletas María');
    });

    test('respeta textos que ya mezclan mayúsculas y minúsculas', () {
      expect(capitalizarSiMayusculas('Han RAn'), 'Han RAn');
      expect(capitalizarSiMayusculas('70g'), '70g');
    });
  });
}
