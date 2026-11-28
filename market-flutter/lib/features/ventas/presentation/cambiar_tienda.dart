import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/application/auth_notifier.dart';
import '../application/carrito_notifier.dart';

/// Cambia de tienda sin cerrar sesión: limpia la tienda activa y el router
/// lleva solo al selector (`/tienda`, ver redirect en `app_router.dart`).
/// El carrito pertenece a la tienda actual (precios/existencias de ella),
/// así que si tiene productos se pide confirmación y se vacía. Las ventas
/// pendientes de sincronizar no se tocan: cada una guarda su propia tienda.
Future<void> cambiarTiendaConConfirmacion(
  BuildContext context,
  WidgetRef ref,
) async {
  final carrito = ref.read(carritoProvider);
  if (!carrito.estaVacio) {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cambiar de tienda?'),
        content: const Text(
          'El carrito actual tiene productos y se vaciará, porque sus precios '
          'y existencias son de esta tienda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Vaciar y cambiar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;
    ref.read(carritoProvider.notifier).vaciar();
  }
  ref.read(tiendaActivaProvider.notifier).seleccionar(null);
}
