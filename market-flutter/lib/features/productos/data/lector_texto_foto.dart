import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'texto_detectado.dart';

/// Reconocimiento de texto (OCR) EN EL DISPOSITIVO con Google ML Kit: gratis,
/// sin internet, la foto nunca sale del celular. Solo Android/iOS — en web
/// [disponible] es `false` y la pantalla no ofrece la función.
class LectorTextoFoto {
  const LectorTextoFoto();

  bool get disponible =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Líneas de la foto en [rutaArchivo], ya ordenadas por tamaño de letra.
  /// Cualquier fallo del reconocedor devuelve lista vacía — es una ayuda,
  /// nunca debe bloquear el alta.
  Future<List<String>> leer(String rutaArchivo) async {
    if (!disponible) return const [];
    final reconocedor = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final resultado = await reconocedor.processImage(
        InputImage.fromFilePath(rutaArchivo),
      );
      return ordenarTextoDetectado([
        for (final bloque in resultado.blocks)
          for (final linea in bloque.lines)
            LineaDetectada(linea.text, linea.boundingBox.height),
      ]);
    } catch (_) {
      return const [];
    } finally {
      await reconocedor.close();
    }
  }
}
