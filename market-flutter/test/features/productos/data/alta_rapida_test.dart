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

  group('precioSugeridoDesdeCosto', () {
    Decimal d(String s) => Decimal.parse(s);

    test('aplica el margen y redondea hacia arriba a Q0.25', () {
      // 3.80 × 1.30 = 4.94 → 5.00
      expect(precioSugeridoDesdeCosto(d('3.80'), d('0.30')), d('5.00'));
      // 10 × 1.30 = 13.00 exacto → se queda en 13.00
      expect(precioSugeridoDesdeCosto(d('10'), d('0.30')), d('13'));
      // 1.00 × 1.30 = 1.30 → 1.50
      expect(precioSugeridoDesdeCosto(d('1.00'), d('0.30')), d('1.50'));
    });
  });

  group('precioMasComun', () {
    PrecioTiendaGrupo p(int id, String precio) => PrecioTiendaGrupo(
      tiendaId: id,
      tiendaNombre: 'T$id',
      precioVenta: Decimal.parse(precio),
    );

    test(
      'elige el precio más repetido; en empate, el de la primera tienda',
      () {
        expect(
          precioMasComun([p(1, '8.00'), p(2, '8.50'), p(3, '8.5')]),
          Decimal.parse('8.50'),
        );
        expect(
          precioMasComun([p(1, '7.00'), p(2, '9.00')]),
          Decimal.parse('7.00'),
        );
        expect(precioMasComun([]), isNull);
      },
    );
  });

  test('ConsultaCodigoBarras parsea precios del grupo y margen', () {
    final consulta = ConsultaCodigoBarras.fromJson({
      'existente': null,
      'configuracionTienda': null,
      'sugerencia': null,
      'preciosGrupo': [
        {'tiendaId': 2, 'tiendaNombre': 'Zona 10', 'precioVenta': '8.50'},
      ],
      'margenSugerido': '0.35',
    });
    expect(consulta.preciosGrupo.single.tiendaNombre, 'Zona 10');
    expect(consulta.margenSugerido, Decimal.parse('0.35'));
  });

  test(
    'ConsultaCodigoBarras sin campos nuevos (backend viejo) usa defaults',
    () {
      final consulta = ConsultaCodigoBarras.fromJson({'existente': null});
      expect(consulta.preciosGrupo, isEmpty);
      expect(consulta.margenSugerido, margenSugeridoPorDefecto);
    },
  );

  group('validarExistenciaInicial', () {
    ({ExistenciaInicial? valor, String? error}) v(
      String cantidad,
      String costo, {
      bool tienePrecio = true,
    }) => validarExistenciaInicial(
      cantidadTexto: cantidad,
      costoTexto: costo,
      tienePrecio: tienePrecio,
    );

    test('vacía = no registrar existencia, sin error', () {
      final r = v('', '');
      expect(r.valor, isNull);
      expect(r.error, isNull);
    });

    test('válida devuelve cantidad y costo (acepta coma decimal)', () {
      final r = v('24', '3,80');
      expect(r.error, isNull);
      expect(r.valor!.cantidad, Decimal.fromInt(24));
      expect(r.valor!.costo, Decimal.parse('3.80'));
    });

    test('rechaza cantidad no entera o cero', () {
      expect(v('2.5', '1').error, contains('entero'));
      expect(v('0', '1').error, contains('entero'));
    });

    test('exige precio y costo, y costo con máximo 2 decimales', () {
      expect(v('5', '1', tienePrecio: false).error, contains('precio'));
      expect(v('5', '').error, contains('costo'));
      expect(v('5', '1.234').error, contains('2 decimales'));
    });
  });

  group('descripcionCortaSugerida', () {
    test('marca · presentación', () {
      expect(
        descripcionCortaSugerida(marca: 'Han RAn', presentacion: '70g'),
        'Han RAn · 70g',
      );
    });

    test('omite partes vacías y devuelve null si no hay nada', () {
      expect(descripcionCortaSugerida(marca: 'Gamesa'), 'Gamesa');
      expect(
        descripcionCortaSugerida(marca: ' ', presentacion: '600 ml'),
        '600 ml',
      );
      expect(descripcionCortaSugerida(), isNull);
    });

    test('recorta a 100 caracteres', () {
      final texto = descripcionCortaSugerida(marca: 'M' * 120);
      expect(texto!.length, 100);
    });
  });

  test('AnalisisFoto parsea la sugerencia de la IA y arma el nombre', () {
    final a = AnalisisFoto.fromJson({
      'nombre': 'Champú anti comezón',
      'marca': 'Head & Shoulders',
      'marcaId': 10,
      'presentacion': '650 ml',
      'categoriaId': 2,
      'unidadMedidaId': null,
      'fuente': 'ChatGPT',
    });
    expect(a.marcaId, 10);
    expect(a.unidadMedidaId, isNull);
    expect(a.nombreConPresentacion, 'Champú anti comezón 650 ml');
    expect(a.fuente, 'ChatGPT');
    expect(a.categoriaNueva, isNull);
  });

  test('AnalisisFoto trae la categoría nueva propuesta por la IA', () {
    final a = AnalisisFoto.fromJson({
      'nombre': 'Jugo de naranja',
      'categoriaId': null,
      'categoriaNueva': 'Bebidas',
    });
    expect(a.categoriaId, isNull);
    expect(a.categoriaNueva, 'Bebidas');
  });

  group('mismoNombreCatalogo', () {
    test('ignora mayúsculas, acentos, espacios y signos', () {
      expect(
        mismoNombreCatalogo('Cuidado Personal', 'cuidado-personal'),
        isTrue,
      );
      expect(mismoNombreCatalogo('Lácteos', 'LACTEOS'), isTrue);
    });

    test('no acepta prefijos ni vacíos', () {
      expect(mismoNombreCatalogo('Bebidas', 'Bebidas alcohólicas'), isFalse);
      expect(mismoNombreCatalogo('  ', ''), isFalse);
    });
  });
}
