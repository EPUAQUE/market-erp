import 'package:decimal/decimal.dart';
import 'peso.dart';

/// Una línea del carrito. Cantidad es `Decimal`: los productos por unidad
/// siempre llevan enteros (el carrito solo suma/resta de 1 en 1), y los que se
/// venden por peso ([permiteFraccion], p. ej. Libra) llevan hasta 4 decimales.
/// El backend valida lo mismo por la unidad de medida del producto.
class LineaCarrito {
  const LineaCarrito({
    required this.productoId,
    required this.nombre,
    required this.precioUnitario,
    required this.cantidad,
    this.permiteFraccion = false,
    this.unidadAbreviacion,
  });

  final int productoId;
  final String nombre;
  final Decimal precioUnitario;
  final Decimal cantidad;
  final bool permiteFraccion;
  final String? unidadAbreviacion;

  /// Redondeado a centavos por línea, igual que `LineaVenta.subtotal()` en el
  /// backend: 0.3333 lb × Q7.25 se cobra Q2.42 y el ticket suma exacto.
  Decimal get subtotal => (precioUnitario * cantidad).round(scale: 2);

  String get cantidadTexto => formatearCantidad(
    cantidad,
    permiteFraccion: permiteFraccion,
    unidadAbreviacion: unidadAbreviacion,
  );

  LineaCarrito conCantidad(Decimal nuevaCantidad) {
    return LineaCarrito(
      productoId: productoId,
      nombre: nombre,
      precioUnitario: precioUnitario,
      cantidad: nuevaCantidad,
      permiteFraccion: permiteFraccion,
      unidadAbreviacion: unidadAbreviacion,
    );
  }
}

/// Estado puro del carrito — sin Flutter ni Riverpod, solo las reglas de
/// negocio de cliente (sumar/restar líneas, calcular total y cambio).
class CarritoState {
  const CarritoState({this.lineas = const []});

  final List<LineaCarrito> lineas;

  Decimal get total => lineas.fold(Decimal.zero, (acc, l) => acc + l.subtotal);

  bool get estaVacio => lineas.isEmpty;

  CarritoState agregar(LineaCarrito nueva) {
    final index = lineas.indexWhere((l) => l.productoId == nueva.productoId);
    if (index == -1) {
      return CarritoState(lineas: [...lineas, nueva]);
    }
    final actualizada = lineas[index].conCantidad(
      lineas[index].cantidad + nueva.cantidad,
    );
    final copia = [...lineas]..[index] = actualizada;
    return CarritoState(lineas: copia);
  }

  CarritoState actualizarCantidad(int productoId, Decimal cantidad) {
    if (cantidad <= Decimal.zero) return quitar(productoId);
    final copia = lineas
        .map((l) => l.productoId == productoId ? l.conCantidad(cantidad) : l)
        .toList();
    return CarritoState(lineas: copia);
  }

  CarritoState quitar(int productoId) {
    return CarritoState(
      lineas: lineas.where((l) => l.productoId != productoId).toList(),
    );
  }

  CarritoState vaciar() => const CarritoState();
}

/// Cambio a entregar en un pago en efectivo. `null` si el monto recibido no
/// alcanza — nunca se muestra un cambio negativo.
Decimal? calcularCambio({
  required Decimal total,
  required Decimal montoRecibido,
}) {
  if (montoRecibido < total) return null;
  return montoRecibido - total;
}
