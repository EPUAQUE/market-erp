import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../data/alta_rapida.dart';
import '../data/alta_rapida_api.dart';

final altaRapidaApiProvider = Provider<AltaRapidaApi>(
  (ref) => AltaRapidaApi(ApiClient.instance),
);

/// Si el servidor tiene la IA de fotos configurada (se consulta una vez).
final analisisFotoDisponibleProvider = FutureProvider<bool>(
  (ref) => ref.watch(altaRapidaApiProvider).analisisFotoDisponible(),
);

/// Solo activas — no tiene sentido crear un producto con una marca dada de baja.
final marcasActivasProvider = FutureProvider<List<OpcionCatalogo>>((ref) async {
  final marcas = await ref.watch(altaRapidaApiProvider).listarMarcas();
  return marcas.where((m) => m.activa).toList()
    ..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
});

final unidadesActivasProvider = FutureProvider<List<OpcionCatalogo>>((
  ref,
) async {
  final unidades = await ref.watch(altaRapidaApiProvider).listarUnidades();
  return unidades.where((u) => u.activa).toList();
});
