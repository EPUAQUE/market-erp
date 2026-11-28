import '../../../core/network/api_client.dart';

/// Tienda elegible en el selector — nombre real para no mostrar "Tienda #1".
class TiendaOpcion {
  const TiendaOpcion({
    required this.id,
    required this.nombre,
    this.activa = true,
  });

  factory TiendaOpcion.fromJson(Map<String, dynamic> json) {
    return TiendaOpcion(
      id: json['id'] as int,
      nombre: json['nombre'] as String,
      activa: json['estado'] != 'INACTIVA',
    );
  }

  final int id;
  final String nombre;
  final bool activa;
}

class TiendasApi {
  TiendasApi(this._client);

  final ApiClient _client;

  /// `GET /tiendas` no exige permiso especial y el backend ya filtra por
  /// alcance (`TiendaServiceImpl.listar`): un usuario con alcance global
  /// recibe todas, uno normal solo las suyas — más completo que los
  /// `tiendaIds` de `/me`, que para un admin global pueden venir vacíos.
  Future<List<TiendaOpcion>> listar() {
    return _client.get<List<TiendaOpcion>>(
      '/api/v1/tiendas',
      parser: (data) => (data as List<dynamic>)
          .map((json) => TiendaOpcion.fromJson(json as Map<String, dynamic>))
          .toList(),
    );
  }
}
