import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/features/productos/data/alta_rapida.dart';

void main() {
  const marcas = [
    OpcionCatalogo(id: 1, nombre: 'Coca-Cola', activa: true),
    OpcionCatalogo(id: 2, nombre: 'Coca', activa: true),
    OpcionCatalogo(id: 3, nombre: 'Gamesa', activa: true),
    OpcionCatalogo(id: 4, nombre: 'Señorial', activa: true),
  ];

  group('buscarOpcionPorNombre', () {
    test('coincide ignorando mayúsculas, guiones y acentos', () {
      expect(buscarOpcionPorNombre(marcas, 'coca cola')?.id, 1);
      expect(buscarOpcionPorNombre(marcas, 'SENORIAL')?.id, 4);
    });

    test('acepta la marca propia más larga que sea prefijo', () {
      expect(buscarOpcionPorNombre(marcas, 'COCA-COLA SERVICES SA/NV')?.id, 1);
    });

    test('sin coincidencia devuelve null', () {
      expect(buscarOpcionPorNombre(marcas, 'Pepsi'), isNull);
      expect(buscarOpcionPorNombre(marcas, ''), isNull);
      expect(buscarOpcionPorNombre(marcas, null), isNull);
    });
  });

  test('nombreConPresentacion agrega la cantidad solo si falta', () {
    expect(
      const SugerenciaProducto(
        nombre: 'Coca-Cola Original',
        cantidad: '330 ml',
      ).nombreConPresentacion,
      'Coca-Cola Original 330 ml',
    );
    expect(
      const SugerenciaProducto(
        nombre: 'Agua 600 ml',
        cantidad: '600 ml',
      ).nombreConPresentacion,
      'Agua 600 ml',
    );
  });

  test('ConsultaCodigoBarras parsea producto existente con precio', () {
    final consulta = ConsultaCodigoBarras.fromJson({
      'existente': {
        'id': 10,
        'codigoInterno': 'P1',
        'nombre': 'Leche',
        'imagenUrl': null,
        'activo': true,
      },
      'configuracionTienda': {'precioVenta': '12.50'},
      'sugerencia': null,
    });
    expect(consulta.existente?.id, 10);
    expect(consulta.precioVentaTienda, Decimal.parse('12.5'));
    expect(consulta.sugerencia, isNull);
  });

  test('ConsultaCodigoBarras parsea sugerencia sin existente', () {
    final consulta = ConsultaCodigoBarras.fromJson({
      'existente': null,
      'configuracionTienda': null,
      'sugerencia': {'nombre': 'Galletas', 'marca': 'Gamesa'},
    });
    expect(consulta.existente, isNull);
    expect(consulta.precioVentaTienda, isNull);
    expect(consulta.sugerencia?.marca, 'Gamesa');
  });
}
