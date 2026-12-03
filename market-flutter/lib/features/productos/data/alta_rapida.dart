import 'package:decimal/decimal.dart';
import '../../../core/util/decimal_input.dart';

/// Marca o unidad de medida — mismo shape (`id`, `nombre`, `estado`) en
/// `GET /marcas` y `GET /unidades-medida` (market-backend).
class OpcionCatalogo {
  const OpcionCatalogo({
    required this.id,
    required this.nombre,
    required this.activa,
  });

  factory OpcionCatalogo.fromJson(Map<String, dynamic> json) {
    final abreviacion = json['abreviacion'] as String?;
    final nombre = json['nombre'] as String;
    return OpcionCatalogo(
      id: json['id'] as int,
      nombre: abreviacion == null || abreviacion.isEmpty
          ? nombre
          : '$nombre ($abreviacion)',
      activa: json['estado'] == 'ACTIVA',
    );
  }

  final int id;
  final String nombre;
  final bool activa;
}

/// Datos sugeridos por Open Food Facts para un código que no existe en el
/// catálogo propio. Cualquier campo puede venir en `null`.
class SugerenciaProducto {
  const SugerenciaProducto({
    this.nombre,
    this.marca,
    this.cantidad,
    this.imagenUrl,
    this.fuente,
  });

  factory SugerenciaProducto.fromJson(Map<String, dynamic> json) {
    return SugerenciaProducto(
      nombre: json['nombre'] as String?,
      marca: json['marca'] as String?,
      cantidad: json['cantidad'] as String?,
      imagenUrl: json['imagenUrl'] as String?,
      fuente: json['fuente'] as String?,
    );
  }

  final String? nombre;
  final String? marca;
  final String? cantidad;
  final String? imagenUrl;
  final String? fuente;

  /// "Coca-Cola Original" + "600 ml" → "Coca-Cola Original 600 ml", salvo
  /// que el nombre ya incluya la presentación.
  String? get nombreConPresentacion {
    final base = nombre;
    if (base == null) return null;
    final c = cantidad;
    if (c == null || base.toLowerCase().contains(c.toLowerCase())) return base;
    final completo = '$base $c';
    return completo.length > 150 ? base : completo;
  }
}

class ProductoExistente {
  const ProductoExistente({
    required this.id,
    required this.codigoInterno,
    required this.nombre,
    this.imagenUrl,
    required this.activo,
  });

  factory ProductoExistente.fromJson(Map<String, dynamic> json) {
    return ProductoExistente(
      id: json['id'] as int,
      codigoInterno: json['codigoInterno'] as String,
      nombre: json['nombre'] as String,
      imagenUrl: json['imagenUrl'] as String?,
      activo: json['activo'] as bool? ?? true,
    );
  }

  final int id;
  final String codigoInterno;
  final String nombre;
  final String? imagenUrl;
  final bool activo;
}

/// Respuesta de `GET /productos/alta-rapida/consulta`.
/// Precio vigente del producto en otra tienda del mismo grupo.
class PrecioTiendaGrupo {
  const PrecioTiendaGrupo({
    required this.tiendaId,
    required this.tiendaNombre,
    required this.precioVenta,
  });

  factory PrecioTiendaGrupo.fromJson(Map<String, dynamic> json) {
    return PrecioTiendaGrupo(
      tiendaId: json['tiendaId'] as int,
      tiendaNombre: json['tiendaNombre'] as String,
      precioVenta: Decimal.parse(json['precioVenta'] as String),
    );
  }

  final int tiendaId;
  final String tiendaNombre;
  final Decimal precioVenta;
}

class ConsultaCodigoBarras {
  ConsultaCodigoBarras({
    this.existente,
    this.precioVentaTienda,
    this.sugerencia,
    this.preciosGrupo = const [],
    Decimal? margenSugerido,
  }) : margenSugerido = margenSugerido ?? margenSugeridoPorDefecto;

  factory ConsultaCodigoBarras.fromJson(Map<String, dynamic> json) {
    final existente = json['existente'] as Map<String, dynamic>?;
    final config = json['configuracionTienda'] as Map<String, dynamic>?;
    final sugerencia = json['sugerencia'] as Map<String, dynamic>?;
    final margen = json['margenSugerido'] as String?;
    return ConsultaCodigoBarras(
      existente: existente == null
          ? null
          : ProductoExistente.fromJson(existente),
      precioVentaTienda: config == null
          ? null
          : Decimal.parse(config['precioVenta'] as String),
      sugerencia: sugerencia == null
          ? null
          : SugerenciaProducto.fromJson(sugerencia),
      // Backend anterior a esta versión no manda estos campos.
      preciosGrupo: ((json['preciosGrupo'] as List<dynamic>?) ?? const [])
          .map((p) => PrecioTiendaGrupo.fromJson(p as Map<String, dynamic>))
          .toList(),
      margenSugerido: margen == null ? null : Decimal.tryParse(margen),
    );
  }

  final ProductoExistente? existente;

  /// `null` si el producto existente no está asignado a la tienda activa.
  final Decimal? precioVentaTienda;
  final SugerenciaProducto? sugerencia;

  /// Solo viene con datos si el producto existe pero no está en esta tienda.
  final List<PrecioTiendaGrupo> preciosGrupo;
  final Decimal margenSugerido;
}

/// Descripción corta automática del alta rápida: "Marca · presentación"
/// (p. ej. "Han RAn · 70g"), la línea gris bajo el nombre en la tarjeta del
/// POS, que ayuda a distinguir productos parecidos. Omite las partes vacías;
/// `null` si no hay nada que poner. Máx. 100 caracteres (límite del backend).
String? descripcionCortaSugerida({String? marca, String? presentacion}) {
  final partes = [
    for (final p in [marca, presentacion])
      if (p != null && p.trim().isNotEmpty) p.trim(),
  ];
  if (partes.isEmpty) return null;
  final texto = partes.join(' · ');
  return texto.length <= 100 ? texto : texto.substring(0, 100).trim();
}

/// Sugerencia de la IA (ChatGPT) a partir de la foto del empaque — ver
/// `POST /productos/alta-rapida/analizar-foto`. Los ids ya vienen resueltos
/// contra el catálogo propio; `marca` trae el texto leído aunque no exista.
/// `categoriaNueva` solo viene si ninguna categoría propia encaja (nombre
/// general propuesto por la IA, para crearla al guardar).
class AnalisisFoto {
  const AnalisisFoto({
    this.nombre,
    this.marca,
    this.marcaId,
    this.presentacion,
    this.categoriaId,
    this.categoriaNueva,
    this.unidadMedidaId,
    this.fuente,
  });

  factory AnalisisFoto.fromJson(Map<String, dynamic> json) {
    return AnalisisFoto(
      nombre: json['nombre'] as String?,
      marca: json['marca'] as String?,
      marcaId: json['marcaId'] as int?,
      presentacion: json['presentacion'] as String?,
      categoriaId: json['categoriaId'] as int?,
      categoriaNueva: json['categoriaNueva'] as String?,
      unidadMedidaId: json['unidadMedidaId'] as int?,
      fuente: json['fuente'] as String?,
    );
  }

  final String? nombre;
  final String? marca;
  final int? marcaId;
  final String? presentacion;
  final int? categoriaId;
  final String? categoriaNueva;
  final int? unidadMedidaId;
  final String? fuente;

  /// Nombre con la presentación al final, como lo arma Open Food Facts.
  String? get nombreConPresentacion => SugerenciaProducto(
    nombre: nombre,
    cantidad: presentacion,
  ).nombreConPresentacion;
}

typedef ExistenciaInicial = ({Decimal cantidad, Decimal costo});

/// Valida los campos de existencia inicial con las mismas reglas que el
/// backend (`RegistrarMovimientoRequest`), para avisar ANTES de crear el
/// producto y no dejarlo a medias. Cantidad vacía = no registrar existencia
/// (`valor` y `error` en null).
({ExistenciaInicial? valor, String? error}) validarExistenciaInicial({
  required String cantidadTexto,
  required String costoTexto,
  required bool tienePrecio,
}) {
  if (cantidadTexto.trim().isEmpty) return (valor: null, error: null);
  final cantidad = parseDecimalInput(cantidadTexto);
  if (cantidad == null || cantidad <= Decimal.zero || !cantidad.isInteger) {
    return (
      valor: null,
      error: 'La existencia debe ser un número entero mayor que 0.',
    );
  }
  if (!tienePrecio) {
    return (
      valor: null,
      error:
          'Para registrar existencia el producto necesita precio de venta '
          '(sin precio no queda asignado a la tienda).',
    );
  }
  final costo = parseDecimalInput(costoTexto);
  if (costo == null || costo < Decimal.zero) {
    return (
      valor: null,
      error:
          'Para registrar existencia escribe el costo unitario — '
          'se usa para el costo del inventario y las utilidades.',
    );
  }
  if (costo.scale > 2) {
    return (valor: null, error: 'El costo no puede tener más de 2 decimales.');
  }
  return (valor: (cantidad: cantidad, costo: costo), error: null);
}

final margenSugeridoPorDefecto = Decimal.parse('0.30');
final _pasoRedondeo = Decimal.parse('0.25');

/// `costo × (1 + margen)` redondeado HACIA ARRIBA al siguiente Q0.25 — hacia
/// arriba para no comerse el margen; Q0.25 es la moneda más chica de uso
/// común en Guatemala.
Decimal precioSugeridoDesdeCosto(Decimal costo, Decimal margen) {
  final bruto = costo * (Decimal.one + margen);
  final pasos = (bruto / _pasoRedondeo).ceil();
  return Decimal.fromBigInt(pasos) * _pasoRedondeo;
}

/// El precio que más se repite entre las tiendas del grupo (en empate, el de
/// la primera tienda). `null` si la lista está vacía.
Decimal? precioMasComun(List<PrecioTiendaGrupo> precios) {
  if (precios.isEmpty) return null;
  final conteo = <Decimal, int>{};
  for (final p in precios) {
    conteo[p.precioVenta] = (conteo[p.precioVenta] ?? 0) + 1;
  }
  var mejor = precios.first.precioVenta;
  for (final p in precios) {
    if (conteo[p.precioVenta]! > conteo[mejor]!) mejor = p.precioVenta;
  }
  return mejor;
}

/// Mismo nombre de catálogo ignorando mayúsculas, acentos, espacios y signos
/// ("Cuidado Personal" == "cuidado-personal"). Sin prefijos, a diferencia de
/// [buscarOpcionPorNombre].
bool mismoNombreCatalogo(String a, String b) {
  final na = _normalizar(a);
  return na.isNotEmpty && na == _normalizar(b);
}

String _normalizar(String texto) {
  const conAcento = 'áéíóúüñÁÉÍÓÚÜÑ';
  const sinAcento = 'aeiouunAEIOUUN';
  final buffer = StringBuffer();
  for (final rune in texto.trim().runes) {
    final c = String.fromCharCode(rune);
    final i = conAcento.indexOf(c);
    buffer.write(i >= 0 ? sinAcento[i] : c);
  }
  return buffer.toString().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
}

/// Busca la marca sugerida por Open Food Facts entre las marcas propias,
/// ignorando mayúsculas, acentos, espacios y guiones ("Coca Cola" ==
/// "Coca-Cola"). Si no hay coincidencia exacta, acepta la marca propia más
/// larga que sea prefijo de la sugerida — Open Food Facts suele traer la
/// razón social ("COCA-COLA SERVICES SA/NV" → "Coca-Cola"). `null` si nada
/// coincide.
OpcionCatalogo? buscarOpcionPorNombre(
  List<OpcionCatalogo> opciones,
  String? nombre,
) {
  if (nombre == null || nombre.trim().isEmpty) return null;
  final buscado = _normalizar(nombre);
  if (buscado.isEmpty) return null;
  OpcionCatalogo? mejorPrefijo;
  var largoMejor = 0;
  for (final opcion in opciones) {
    final propio = _normalizar(opcion.nombre);
    if (propio == buscado) return opcion;
    if (propio.length >= 4 &&
        buscado.startsWith(propio) &&
        propio.length > largoMejor) {
      mejorPrefijo = opcion;
      largoMejor = propio.length;
    }
  }
  return mejorPrefijo;
}
