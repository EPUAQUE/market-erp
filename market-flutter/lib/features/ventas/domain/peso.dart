import 'package:decimal/decimal.dart';

/// Venta por peso: los productos cuya unidad permite fracción (Libra) se
/// cobran por libra con hasta 4 decimales, igual que el backend
/// (`NUMERIC(12,4)`). El cajero puede escribir onzas; se convierten a libras
/// antes de entrar al carrito, así el inventario y el precio siguen en libras.

/// Decimales máximos de una cantidad (1 oz = 0.0625 lb exacto).
const int decimalesCantidad = 4;

final Decimal _onzasPorLibra = Decimal.fromInt(16);

/// Onzas → libras, redondeado a [decimalesCantidad] decimales.
Decimal onzasALibras(Decimal onzas) {
  return (onzas / _onzasPorLibra)
      .toDecimal(scaleOnInfinitePrecision: 10)
      .round(scale: decimalesCantidad);
}

/// Libras → onzas (para mostrar una cantidad ya cargada en modo onzas).
Decimal librasAOnzas(Decimal libras) => libras * _onzasPorLibra;

/// Cantidad legible: "0.25 lb" en productos por peso, "3" en los demás.
String formatearCantidad(
  Decimal cantidad, {
  bool permiteFraccion = false,
  String? unidadAbreviacion,
}) {
  final texto = cantidad.toString();
  if (permiteFraccion &&
      unidadAbreviacion != null &&
      unidadAbreviacion.isNotEmpty) {
    return '$texto $unidadAbreviacion';
  }
  return texto;
}

/// Interpreta lo que escribió el cajero ("0.5", ",75", "1.25"). Devuelve
/// `null` si no es un número positivo o si tiene más decimales de los que
/// admite el backend.
Decimal? parsearCantidadPeso(String texto) {
  final limpio = texto.trim().replaceAll(',', '.');
  if (limpio.isEmpty) return null;
  final valor = Decimal.tryParse(limpio.startsWith('.') ? '0$limpio' : limpio);
  if (valor == null || valor <= Decimal.zero) return null;
  if (valor.scale > decimalesCantidad + 2) return null;
  return valor;
}
