import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../data/tiendas_api.dart';
import 'auth_notifier.dart';

final tiendasApiProvider = Provider<TiendasApi>(
  (ref) => TiendasApi(ApiClient.instance),
);

/// Tiendas activas que el usuario puede elegir, con nombre real. Se recarga
/// al cambiar de sesión. Si `GET /tiendas` falla (sin red, etc.) cae a los
/// `tiendaIds` de la sesión con nombre genérico — el selector nunca queda
/// vacío por un problema de red si la sesión sí trae tiendas.
final tiendasDisponiblesProvider = FutureProvider<List<TiendaOpcion>>((
  ref,
) async {
  final sesion = ref.watch(authNotifierProvider).value;
  if (sesion == null) return const [];
  final respaldo = [
    for (final id in sesion.tiendaIds)
      TiendaOpcion(id: id, nombre: 'Tienda #$id'),
  ];
  try {
    final tiendas = await ref.watch(tiendasApiProvider).listar();
    final activas = tiendas.where((t) => t.activa).toList();
    return activas.isEmpty ? respaldo : activas;
  } catch (_) {
    return respaldo;
  }
});

/// Nombre de la tienda activa para mostrar en la barra (POS, alta rápida).
/// `null` sin tienda; "Tienda #id" mientras carga o si no se encuentra.
final nombreTiendaActivaProvider = Provider<String?>((ref) {
  final tiendaId = ref.watch(tiendaActivaProvider);
  if (tiendaId == null) return null;
  final tiendas = ref.watch(tiendasDisponiblesProvider).value ?? const [];
  for (final t in tiendas) {
    if (t.id == tiendaId) return t.nombre;
  }
  return 'Tienda #$tiendaId';
});

/// Hay más de una tienda para elegir → mostrar "Cambiar tienda".
final puedeCambiarTiendaProvider = Provider<bool>((ref) {
  final tiendas = ref.watch(tiendasDisponiblesProvider).value ?? const [];
  return tiendas.length > 1;
});
