import 'dart:typed_data';

enum Alineacion { izquierda, centro, derecha }

/// Generador mínimo de comandos ESC/POS — solo lo que usa el ticket de venta
/// (texto, negrita, doble tamaño, alineación, avance y corte). Sin
/// dependencias: las térmicas SAT (15T2U / Q22UE) y casi cualquier térmica
/// genérica entienden este subconjunto.
///
/// El texto se codifica en la página de códigos PC850 (`ESC t 2`), que
/// cubre las tildes, ñ, ¿ y ¡ del español. Cualquier otro carácter fuera de
/// ASCII se reemplaza por su letra base o por `?`.
class EscPos {
  EscPos({this.columnas = 48}) {
    _bytes.addAll([0x1B, 0x40]); // ESC @ — reinicia la impresora
    _bytes.addAll([0x1B, 0x74, 0x02]); // ESC t 2 — página PC850
  }

  /// 48 columnas = fuente A en papel de 80 mm; 32 en papel de 58 mm.
  final int columnas;
  final _bytes = <int>[];

  Uint8List get bytes => Uint8List.fromList(_bytes);

  void texto(
    String valor, {
    Alineacion alineacion = Alineacion.izquierda,
    bool negrita = false,
    bool doble = false,
  }) {
    _alinear(alineacion);
    if (negrita) _bytes.addAll([0x1B, 0x45, 0x01]);
    if (doble) _bytes.addAll([0x1D, 0x21, 0x11]);
    final ancho = doble ? columnas ~/ 2 : columnas;
    for (final linea in envolver(valor, ancho)) {
      _bytes.addAll(codificarPc850(linea));
      _bytes.add(0x0A);
    }
    if (doble) _bytes.addAll([0x1D, 0x21, 0x00]);
    if (negrita) _bytes.addAll([0x1B, 0x45, 0x00]);
    _alinear(Alineacion.izquierda);
  }

  /// Texto a la izquierda y a la derecha en la misma línea (ej. "Total" …
  /// "Q 25.00"). Si no caben juntos, la izquierda se recorta.
  void fila(String izquierda, String derecha, {bool negrita = false}) {
    final espacio = columnas - derecha.length - 1;
    final izq = izquierda.length > espacio
        ? izquierda.substring(0, espacio < 0 ? 0 : espacio)
        : izquierda;
    texto(
      izq + ' ' * (columnas - izq.length - derecha.length) + derecha,
      negrita: negrita,
    );
  }

  void separador([String caracter = '-']) => texto(caracter * columnas);

  void avanzar([int lineas = 1]) => _bytes.addAll([0x1B, 0x64, lineas]);

  /// Código de barras EAN-13 centrado, con los dígitos impresos debajo.
  /// Se envían solo los primeros 12 dígitos (`GS k 67 12 …`): la impresora
  /// calcula el verificador — es la variante que aceptan TODAS las térmicas
  /// ESC/POS (la de 13 dígitos solo algunos modelos nuevos). Con [codigo]
  /// correcto, el verificador impreso es idéntico.
  void codigoBarrasEan13(String codigo, {int alto = 80, int ancho = 3}) {
    if (!RegExp(r'^\d{12,13}$').hasMatch(codigo)) {
      throw ArgumentError('EAN-13 inválido: $codigo');
    }
    final doce = codigo.substring(0, 12);
    _alinear(Alineacion.centro);
    _bytes.addAll([0x1D, 0x68, alto]); // GS h — alto en puntos
    _bytes.addAll([0x1D, 0x77, ancho]); // GS w — ancho de barra (2-6)
    _bytes.addAll([0x1D, 0x48, 0x02]); // GS H 2 — dígitos debajo
    _bytes.addAll([0x1D, 0x66, 0x00]); // GS f 0 — fuente A para los dígitos
    _bytes.addAll([0x1D, 0x6B, 0x43, 12, ...doce.codeUnits]); // GS k 67 n d…
    _bytes.add(0x0A);
    _alinear(Alineacion.izquierda);
  }

  /// Avanza el papel hasta la cuchilla y hace corte parcial (`GS V 66 n`).
  void cortar() => _bytes.addAll([0x1D, 0x56, 0x42, 0x03]);

  void _alinear(Alineacion alineacion) =>
      _bytes.addAll([0x1B, 0x61, alineacion.index]);
}

/// Parte [valor] en líneas de a lo sumo [ancho] caracteres, cortando en
/// espacios cuando se puede. Respeta los saltos de línea explícitos.
List<String> envolver(String valor, int ancho) {
  final lineas = <String>[];
  for (final parrafo in valor.split('\n')) {
    var resto = parrafo.trimRight();
    if (resto.isEmpty) {
      lineas.add('');
      continue;
    }
    while (resto.length > ancho) {
      var corte = resto.lastIndexOf(' ', ancho);
      if (corte <= 0) corte = ancho;
      lineas.add(resto.substring(0, corte).trimRight());
      resto = resto.substring(corte).trimLeft();
    }
    lineas.add(resto);
  }
  return lineas;
}

const _pc850 = {
  'á': 0xA0, 'é': 0x82, 'í': 0xA1, 'ó': 0xA2, 'ú': 0xA3, //
  'Á': 0xB5, 'É': 0x90, 'Í': 0xD6, 'Ó': 0xE0, 'Ú': 0xE9, //
  'ñ': 0xA4, 'Ñ': 0xA5, 'ü': 0x81, 'Ü': 0x9A, //
  '¿': 0xA8, '¡': 0xAD, '°': 0xF8, //
};

const _sinTilde = {
  'à': 'a', 'è': 'e', 'ì': 'i', 'ò': 'o', 'ù': 'u', //
  'À': 'A', 'È': 'E', 'Ì': 'I', 'Ò': 'O', 'Ù': 'U', //
  '“': '"', '”': '"', '‘': "'", '’': "'", '–': '-', '—': '-', //
};

List<int> codificarPc850(String valor) {
  final salida = <int>[];
  for (final rune in valor.runes) {
    if (rune < 0x80) {
      salida.add(rune);
      continue;
    }
    final caracter = String.fromCharCode(rune);
    final codigo = _pc850[caracter];
    if (codigo != null) {
      salida.add(codigo);
    } else {
      salida.addAll((_sinTilde[caracter] ?? '?').codeUnits);
    }
  }
  return salida;
}
