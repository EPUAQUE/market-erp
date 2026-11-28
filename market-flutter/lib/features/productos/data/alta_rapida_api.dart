import 'dart:typed_data';
import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import '../../../core/network/api_client.dart';
import 'alta_rapida.dart';

class AltaRapidaApi {
  AltaRapidaApi(this._client);

  final ApiClient _client;

  /// Busca el código en el catálogo propio; si no existe, el backend consulta
  /// Open Food Facts y devuelve la sugerencia (o nada si no aparece).
  Future<ConsultaCodigoBarras> consultar({
    required String codigoBarras,
    required int tiendaId,
  }) {
    return _client.get<ConsultaCodigoBarras>(
      '/api/v1/productos/alta-rapida/consulta',
      query: {'codigoBarras': codigoBarras, 'tiendaId': tiendaId},
      parser: (data) =>
          ConsultaCodigoBarras.fromJson(data as Map<String, dynamic>),
    );
  }

  /// Siguiente código EAN-13 interno libre ("20…", rango GS1 reservado para
  /// uso de la tienda) para un producto sin código de barras.
  Future<String> siguienteCodigoInterno() {
    return _client.get<String>(
      '/api/v1/productos/alta-rapida/codigo-interno-siguiente',
      parser: (data) =>
          (data as Map<String, dynamic>)['codigoBarras'] as String,
    );
  }

  /// Crea el producto y (si viene precio) lo asigna a la tienda en una sola
  /// transacción. Devuelve el id del producto creado.
  Future<int> crear({
    required String codigoInterno,
    required String codigoBarras,
    required String nombre,
    required int categoriaId,
    required int marcaId,
    required int unidadMedidaId,
    required int tiendaId,
    Decimal? precioVenta,
    String? imagenUrl,
    String? descripcionCorta,
  }) {
    return _client.post<int>(
      '/api/v1/productos/alta-rapida',
      data: {
        'codigoInterno': codigoInterno,
        'codigoBarras': codigoBarras,
        'nombre': nombre,
        'descripcionCorta': descripcionCorta,
        'categoriaId': categoriaId,
        'marcaId': marcaId,
        'unidadMedidaId': unidadMedidaId,
        'tiendaId': tiendaId,
        'precioVenta': precioVenta?.toString(),
        'imagenUrl': imagenUrl,
      },
      parser: (data) =>
          ((data as Map<String, dynamic>)['producto']
                  as Map<String, dynamic>)['id']
              as int,
    );
  }

  /// Producto que ya existe pero no está asignado a esta tienda — usa el
  /// endpoint normal de configuración por tienda (`PRODUCTOS_EDITAR`).
  Future<void> asignarATienda({
    required int productoId,
    required int tiendaId,
    required Decimal precioVenta,
  }) {
    return _client.post<void>(
      '/api/v1/productos/$productoId/tiendas',
      data: {
        'tiendaId': tiendaId,
        'precioVenta': precioVenta.toString(),
        'stockMinimo': '0',
        'stockMaximo': '0',
        'permitirVenta': true,
        'permitirIngreso': true,
      },
      parser: (_) {},
    );
  }

  /// Sube la foto del producto (`POST /productos/{id}/imagen`, multipart,
  /// `PRODUCTOS_EDITAR`). El backend acepta JPG/PNG/WEBP de hasta 2 MB y
  /// reemplaza la imagen anterior (incluida una URL de Open Food Facts).
  Future<void> subirImagen({
    required int productoId,
    required Uint8List bytes,
    required String nombreArchivo,
  }) {
    final extension = nombreArchivo.split('.').last.toLowerCase();
    final subtipo = switch (extension) {
      'png' => 'png',
      'webp' => 'webp',
      _ => 'jpeg',
    };
    return _client.post<void>(
      '/api/v1/productos/$productoId/imagen',
      data: FormData.fromMap({
        'archivo': MultipartFile.fromBytes(
          bytes,
          filename: nombreArchivo,
          contentType: DioMediaType('image', subtipo),
        ),
      }),
      parser: (_) {},
    );
  }

  Future<List<OpcionCatalogo>> listarMarcas() => _listar('/api/v1/marcas');

  Future<List<OpcionCatalogo>> listarUnidades() =>
      _listar('/api/v1/unidades-medida');

  Future<OpcionCatalogo> crearMarca(String nombre) {
    return _client.post<OpcionCatalogo>(
      '/api/v1/marcas',
      data: {'nombre': nombre},
      parser: (data) => OpcionCatalogo.fromJson(data as Map<String, dynamic>),
    );
  }

  /// Existencia y costo promedio actuales del producto en la tienda
  /// (`GET /inventario/tiendas/{t}/productos/{p}`, `INVENTARIO_VER`).
  /// `null` si no se pudo consultar — la pantalla solo deja de mostrarla.
  Future<({Decimal existencia, Decimal costoPromedio})?> inventarioActual({
    required int tiendaId,
    required int productoId,
  }) async {
    try {
      return await _client.get<({Decimal existencia, Decimal costoPromedio})>(
        '/api/v1/inventario/tiendas/$tiendaId/productos/$productoId',
        parser: (data) {
          final json = data as Map<String, dynamic>;
          return (
            existencia: Decimal.parse(json['existenciaActual'] as String),
            costoPromedio: Decimal.parse(json['costoPromedioActual'] as String),
          );
        },
      );
    } catch (_) {
      return null;
    }
  }

  /// Existencia inicial: movimiento `AJUSTE_POSITIVO` en el kardex
  /// (`POST /inventario/tiendas/{id}/movimientos`, `INVENTARIO_AJUSTAR`).
  /// El backend exige cantidad entera > 0, costo con máx. 2 decimales, y que
  /// el producto esté asignado a la tienda con ingreso permitido (el alta
  /// rápida lo asigna así cuando lleva precio). No es `COMPRA` a propósito:
  /// no hubo compra real, así que no debe aparecer como "último ingreso".
  Future<void> registrarExistenciaInicial({
    required int tiendaId,
    required int productoId,
    required Decimal cantidad,
    required Decimal costoUnitario,
  }) {
    return _client.post<void>(
      '/api/v1/inventario/tiendas/$tiendaId/movimientos',
      data: {
        'productoId': productoId,
        'cantidad': cantidad.toString(),
        'costoUnitario': costoUnitario.toString(),
        'tipoMovimiento': 'AJUSTE_POSITIVO',
      },
      parser: (_) {},
    );
  }

  /// ¿El servidor tiene IA de fotos configurada? (`OPENAI_API_KEY`). Ante
  /// cualquier error se asume que no — el botón simplemente no aparece.
  Future<bool> analisisFotoDisponible() async {
    try {
      return await _client.get<bool>(
        '/api/v1/productos/alta-rapida/capacidades',
        parser: (data) =>
            (data as Map<String, dynamic>)['analisisFotoIa'] as bool? ?? false,
      );
    } catch (_) {
      return false;
    }
  }

  /// Envía la foto a la IA (ChatGPT, vía backend) para identificar el
  /// producto. Puede tardar varios segundos.
  Future<AnalisisFoto> analizarFoto({
    required Uint8List bytes,
    required String nombreArchivo,
  }) {
    final extension = nombreArchivo.split('.').last.toLowerCase();
    final subtipo = switch (extension) {
      'png' => 'png',
      'webp' => 'webp',
      _ => 'jpeg',
    };
    return _client.post<AnalisisFoto>(
      '/api/v1/productos/alta-rapida/analizar-foto',
      data: FormData.fromMap({
        'foto': MultipartFile.fromBytes(
          bytes,
          filename: nombreArchivo,
          contentType: DioMediaType('image', subtipo),
        ),
      }),
      parser: (data) => AnalisisFoto.fromJson(data as Map<String, dynamic>),
    );
  }

  /// `POST /categorias` (`CATEGORIAS_CREAR`). Devuelve el id creado.
  Future<int> crearCategoria(String nombre) {
    return _client.post<int>(
      '/api/v1/categorias',
      data: {'nombre': nombre},
      parser: (data) => (data as Map<String, dynamic>)['id'] as int,
    );
  }

  /// `POST /unidades-medida` (`UNIDADES_MEDIDA_CREAR`).
  Future<OpcionCatalogo> crearUnidad(String nombre, String abreviacion) {
    return _client.post<OpcionCatalogo>(
      '/api/v1/unidades-medida',
      data: {'nombre': nombre, 'abreviacion': abreviacion},
      parser: (data) => OpcionCatalogo.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<OpcionCatalogo>> _listar(String path) {
    return _client.get<List<OpcionCatalogo>>(
      path,
      parser: (data) => (data as List<dynamic>)
          .map((json) => OpcionCatalogo.fromJson(json as Map<String, dynamic>))
          .toList(),
    );
  }
}
