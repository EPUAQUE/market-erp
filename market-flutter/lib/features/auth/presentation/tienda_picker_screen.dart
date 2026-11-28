import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../application/auth_notifier.dart';
import '../application/tiendas_provider.dart';
import 'logout_confirm.dart';

/// Se muestra al ingresar si no hay tienda activa (más de una disponible y
/// ninguna recordada), y desde "Cambiar tienda" en el menú del POS. Muestra
/// el nombre real de cada tienda (`GET /tiendas`); sin red, cae a
/// "Tienda #id" con los ids de la sesión.
class TiendaPickerScreen extends ConsumerWidget {
  const TiendaPickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiendasAsync = ref.watch(tiendasDisponiblesProvider);
    final tiendaActiva = ref.watch(tiendaActivaProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: tiendasAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                // tiendasDisponiblesProvider ya cae a los ids de la sesión
                // ante cualquier error — esto solo cubre lo inesperado.
                error: (_, _) =>
                    const Text('No se pudieron cargar las tiendas.'),
                data: (tiendas) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (tiendas.isEmpty) ...[
                      const Text(
                        'Este usuario no tiene ninguna tienda asignada.',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Contacta a un administrador para que te asigne una tienda antes de continuar.',
                        style: TextStyle(color: Colors.black54),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () =>
                              cerrarSesionConConfirmacion(context, ref),
                          child: const Text('Salir'),
                        ),
                      ),
                    ] else ...[
                      const Text(
                        '¿En qué tienda trabajas hoy?',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Precios, existencias, ventas y caja se registran en '
                        'esta tienda.',
                        style: TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      for (final tienda in tiendas)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            tiendaActiva == tienda.id
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: const Color(0xFF2E8B57),
                          ),
                          title: Text(tienda.nombre),
                          onTap: () => ref
                              .read(tiendaActivaProvider.notifier)
                              .seleccionar(tienda.id),
                        ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF2E8B57),
                          ),
                          onPressed: tiendaActiva == null
                              ? null
                              : () => context.go('/pos'),
                          child: const Text('Continuar'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
