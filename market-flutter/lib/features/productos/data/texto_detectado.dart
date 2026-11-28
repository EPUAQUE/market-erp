/// Una línea de texto reconocida en la foto del empaque, con la altura de
/// su caja en píxeles — proxy del tamaño de letra.
class LineaDetectada {
  const LineaDetectada(this.texto, this.alto);

  final String texto;
  final double alto;
}

final _espacios = RegExp(r'\s+');
final _alfanumerico = RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]');

/// Líneas útiles para el alta rápida, de letra más grande a más chica (lo
/// más grande del empaque suele ser el nombre o la marca). Descarta ruido
/// (menos de 2 caracteres, solo símbolos), repetidas (sin distinguir
/// mayúsculas) y deja a lo sumo [maximo].
List<String> ordenarTextoDetectado(
  List<LineaDetectada> lineas, {
  int maximo = 12,
}) {
  final candidatas =
      [
            for (final l in lineas)
              (texto: l.texto.trim().replaceAll(_espacios, ' '), alto: l.alto),
          ]
          .where((l) => l.texto.length >= 2 && _alfanumerico.hasMatch(l.texto))
          .toList()
        ..sort((a, b) => b.alto.compareTo(a.alto));
  final vistas = <String>{};
  final resultado = <String>[];
  for (final l in candidatas) {
    if (vistas.add(l.texto.toLowerCase())) resultado.add(l.texto);
    if (resultado.length == maximo) break;
  }
  return resultado;
}

/// "GALLINA PICANTE 70G" → "Gallina Picante 70g". Solo toca textos escritos
/// TODO en mayúsculas (así salen muchos empaques); uno con mayúsculas y
/// minúsculas ya viene bien y se respeta. Palabras con dígitos van en
/// minúsculas (presentaciones: "600ML" → "600ml").
String capitalizarSiMayusculas(String texto) {
  final t = texto.trim();
  final tieneLetras = RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]').hasMatch(t);
  if (!tieneLetras || t != t.toUpperCase()) return t;
  return t
      .split(' ')
      .map((palabra) {
        if (palabra.isEmpty) return palabra;
        final minuscula = palabra.toLowerCase();
        if (RegExp(r'\d').hasMatch(palabra)) return minuscula;
        return minuscula[0].toUpperCase() + minuscula.substring(1);
      })
      .join(' ');
}
