import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/tiendas_provider.dart';

/// Título de AppBar con la tienda activa debajo, en pequeño — para que
/// siempre se sepa en qué tienda se registran ventas, precios y existencias.
class TituloConTienda extends ConsumerWidget {
  const TituloConTienda(this.titulo, {super.key});

  final String titulo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tienda = ref.watch(nombreTiendaActivaProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
        if (tienda != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.storefront, size: 13, color: Colors.white70),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  tienda,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
