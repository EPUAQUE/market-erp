import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/config/environment.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/util/decimal_input.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/presentation/titulo_con_tienda.dart';
import '../../impresion/application/impresora_provider.dart';
import '../../impresion/data/impresora_usb.dart';
import '../../impresion/domain/etiqueta_producto.dart';
import '../../inventario/application/inventario_ingresos_provider.dart';
import '../../ventas/presentation/barcode_scanner_screen.dart';
import '../application/alta_rapida_provider.dart';
import '../application/catalogo_provider.dart';
import '../application/categorias_provider.dart';
import '../application/imagenes_producto_provider.dart';
import '../data/alta_rapida.dart';
import '../data/alta_rapida_api.dart';
import '../data/categoria.dart';
import '../data/imagenes_producto_api.dart';
import '../data/lector_texto_foto.dart';
import '../data/texto_detectado.dart';
import '../../../shared/widgets/visor_imagen.dart';

enum _Paso { esperando, consultando, existente, nuevo }

/// Alta rápida de productos por escaneo. Flujo: escanear (cámara o pistola
/// USB/Bluetooth, que escribe en el campo como un teclado) → si el código ya
/// existe se muestra y se pasa al siguiente; si no, se precarga nombre/marca/
/// imagen desde Open Food Facts (vía backend) y solo falta completar lo que
/// no venga. Categoría, marca y unidad se mantienen del producto anterior
/// ("pegajosas") para cargar rápido una caja de productos parecidos.
///
/// Gateada por `PRODUCTOS_CREAR` (hoy solo ADMIN — ver `app_router.dart`).
class AltaRapidaScreen extends ConsumerStatefulWidget {
  const AltaRapidaScreen({super.key});

  @override
  ConsumerState<AltaRapidaScreen> createState() => _AltaRapidaScreenState();
}

class _AltaRapidaScreenState extends ConsumerState<AltaRapidaScreen> {
  final _codigoCtrl = TextEditingController();
  final _codigoFocus = FocusNode();
  final _nombreCtrl = TextEditingController();
  final _codigoInternoCtrl = TextEditingController();
  final _precioCtrl = TextEditingController();
  final _precioAsignarCtrl = TextEditingController();
  final _costoCtrl = TextEditingController();
  final _existenciaCtrl = TextEditingController();
  final _existenciaAsignarCtrl = TextEditingController();
  final _costoAsignarCtrl = TextEditingController();

  /// "Sumar unidades" a un producto que ya está en la tienda.
  final _sumarCtrl = TextEditingController();
  final _costoSumarCtrl = TextEditingController();
  Decimal? _existenciaActual;

  /// Último costo de compra en el grupo (producto existente sin asignar).
  Decimal? _ultimoCosto;

  /// Si el usuario tocó el precio, el costo deja de sobrescribirlo.
  bool _precioEditadoAMano = false;

  _Paso _paso = _Paso.esperando;
  String _codigoActual = '';
  ConsultaCodigoBarras? _consulta;
  String? _error;
  bool _guardando = false;
  bool _ultimoFueCamara = false;
  int _creadosEnSesion = 0;

  /// El código actual lo generó el sistema (producto sin código de barras):
  /// cambia los textos y propone imprimir etiqueta.
  bool _codigoGenerado = false;
  final _copiasEtiquetaCtrl = TextEditingController();

  // "Pegajosos": sobreviven entre productos.
  int? _categoriaId;
  int? _marcaId;
  int? _unidadId;

  /// URL sugerida por Open Food Facts — se descarta si el usuario elige una
  /// foto propia ([_fotoBytes]), que tiene prioridad.
  String? _imagenUrl;
  Uint8List? _fotoBytes;
  String? _fotoNombre;

  /// Fotos ADICIONALES del producto nuevo (además de la principal), para que
  /// quien vende lo reconozca mejor. Se suben al guardar, después de la
  /// principal (`POST /productos/{id}/imagenes`). No se mandan a la IA.
  final List<({Uint8List bytes, String nombre})> _fotosExtra = [];

  final _lector = const LectorTextoFoto();
  bool _leyendoTexto = false;
  bool _analizandoIa = false;

  /// "Datos sugeridos por ChatGPT…" tras usar la IA en el producto actual.
  String? _avisoIa;

  /// Líneas que el OCR encontró en la foto, de letra más grande a más chica.
  List<String> _textoDetectado = const [];
  String? _marcaSugeridaSinCoincidencia;

  /// Marca/categoría que la IA propuso y no existen: quedan elegidas como
  /// "Nueva: …" y se crean recién al GUARDAR — una foto descartada o un
  /// producto que no se guarda no deja catálogo basura. Solo se llenan si la
  /// sesión puede crear (`MARCAS_CREAR`/`CATEGORIAS_CREAR`).
  String? _marcaPorCrear;
  String? _categoriaPorCrear;

  /// El backend rechaza imágenes de más de 2 MB (`app.storage.productos-imagenes-max-bytes`).
  static const _maxBytesFoto = 2 * 1024 * 1024;

  @override
  void dispose() {
    _codigoCtrl.dispose();
    _codigoFocus.dispose();
    _nombreCtrl.dispose();
    _codigoInternoCtrl.dispose();
    _precioCtrl.dispose();
    _precioAsignarCtrl.dispose();
    _costoCtrl.dispose();
    _existenciaCtrl.dispose();
    _existenciaAsignarCtrl.dispose();
    _costoAsignarCtrl.dispose();
    _sumarCtrl.dispose();
    _costoSumarCtrl.dispose();
    _copiasEtiquetaCtrl.dispose();
    super.dispose();
  }

  /// Producto existente pero no asignado a esta tienda. Orden de preferencia:
  /// 1) el precio más común en otras tiendas del grupo (viene en la consulta);
  /// 2) último costo de compra en el grupo × (1 + margen). El costo vive en
  /// `inventario` y se pide aparte (endpoint ya existente, requiere
  /// `INVENTARIO_INGRESOS_VER_GRUPO`); si no hay permiso o falla, solo no se
  /// sugiere — nunca bloquea el alta.
  Future<void> _sugerirPrecioExistente(
    int tiendaId,
    ConsultaCodigoBarras consulta,
  ) async {
    final delGrupo = precioMasComun(consulta.preciosGrupo);
    if (delGrupo != null) _precioAsignarCtrl.text = delGrupo.toString();

    final puedeVerCostos =
        ref
            .read(authNotifierProvider)
            .value
            ?.can('INVENTARIO_INGRESOS_VER_GRUPO') ??
        false;
    if (!puedeVerCostos) return;
    try {
      final ingresos = await ref
          .read(inventarioIngresosApiProvider)
          .obtenerPorGrupo(
            tiendaId: tiendaId,
            productoId: consulta.existente!.id,
          );
      // Ya viene ordenado del más reciente al más viejo.
      if (!mounted || ingresos.isEmpty || _consulta != consulta) return;
      final costo = ingresos.first.costoUnitario;
      setState(() => _ultimoCosto = costo);
      if (_costoAsignarCtrl.text.trim().isEmpty) {
        _costoAsignarCtrl.text = costo.toString();
      }
      if (_precioAsignarCtrl.text.trim().isEmpty) {
        _precioAsignarCtrl.text = precioSugeridoDesdeCosto(
          costo,
          consulta.margenSugerido,
        ).toString();
      }
    } on ApiException {
      // Sin costo no hay sugerencia por costo — el resto sigue igual.
    }
  }

  String _porcentaje(Decimal margen) =>
      '${(margen * Decimal.fromInt(100)).toBigInt()} %';

  void _alCambiarCosto(String texto) {
    final costo = parseDecimalInput(texto);
    final margen = _consulta?.margenSugerido ?? margenSugeridoPorDefecto;
    setState(() {});
    if (costo == null || costo <= Decimal.zero || _precioEditadoAMano) return;
    _precioCtrl.text = precioSugeridoDesdeCosto(costo, margen).toString();
  }

  Future<void> _abrirCamara(int tiendaId) async {
    final codigo = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScannerScreen()),
    );
    if (codigo == null || codigo.trim().isEmpty || !mounted) return;
    _ultimoFueCamara = true;
    _codigoCtrl.text = codigo.trim();
    await _consultar(tiendaId, codigo);
  }

  /// Producto sin código de barras (frutas, pan, artículos sueltos): pide al
  /// backend el siguiente código interno "20…" y abre el formulario de
  /// producto nuevo con él, sin consultar Open Food Facts (no existe ahí).
  Future<void> _generarCodigoInterno() async {
    setState(() {
      _paso = _Paso.consultando;
      _error = null;
    });
    try {
      final codigo = await ref
          .read(altaRapidaApiProvider)
          .siguienteCodigoInterno();
      if (!mounted) return;
      _codigoCtrl.text = codigo;
      await _prepararFormulario(codigo, null);
      if (!mounted) return;
      _copiasEtiquetaCtrl.text = '1';
      setState(() {
        _codigoActual = codigo;
        _codigoGenerado = true;
        _consulta = ConsultaCodigoBarras();
        _paso = _Paso.nuevo;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _paso = _Paso.esperando;
        _error = _textoError(e);
      });
    }
  }

  /// Imprime [copias] etiquetas; devuelve un aviso si falló (sin impresora,
  /// desconectada…) — nunca afecta al producto, que ya quedó guardado.
  Future<String?> _imprimirEtiquetas(
    EtiquetaProducto etiqueta,
    int copias,
  ) async {
    if (copias <= 0) return null;
    try {
      await ref
          .read(impresionTicketsProvider)
          .imprimirEtiquetas(etiqueta, copias: copias);
      return null;
    } on ImpresoraUsbException catch (e) {
      return 'No se imprimió la etiqueta: ${e.message}';
    } catch (e) {
      return 'No se imprimió la etiqueta: $e';
    }
  }

  Future<void> _imprimirEtiquetaExistente(ProductoExistente p) async {
    final ctrl = TextEditingController(text: '1');
    final copias = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Imprimir etiquetas'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Cantidad de etiquetas (máx. 50)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, int.tryParse(ctrl.text) ?? 0),
            child: const Text('Imprimir'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (copias == null || copias <= 0 || !mounted) return;
    final aviso = await _imprimirEtiquetas(
      EtiquetaProducto(
        nombre: p.nombre,
        codigoBarras: _codigoActual,
        precio: _consulta?.precioVentaTienda,
      ),
      copias,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          aviso ?? '${copias.clamp(1, 50)} etiqueta(s) enviada(s).',
        ),
      ),
    );
  }

  Future<void> _consultar(int tiendaId, String codigo) async {
    final limpio = codigo.trim();
    if (limpio.isEmpty) return;
    setState(() {
      _paso = _Paso.consultando;
      _codigoActual = limpio;
      _codigoGenerado = false;
      _error = null;
      _consulta = null;
    });
    _copiasEtiquetaCtrl.clear();
    try {
      final consulta = await ref
          .read(altaRapidaApiProvider)
          .consultar(codigoBarras: limpio, tiendaId: tiendaId);
      if (!mounted) return;
      if (consulta.existente != null) {
        _precioAsignarCtrl.clear();
        _existenciaAsignarCtrl.clear();
        _costoAsignarCtrl.clear();
        _sumarCtrl.clear();
        _costoSumarCtrl.clear();
        setState(() {
          _consulta = consulta;
          _ultimoCosto = null;
          _existenciaActual = null;
          _paso = _Paso.existente;
        });
        if (consulta.precioVentaTienda == null) {
          await _sugerirPrecioExistente(tiendaId, consulta);
        } else {
          await _cargarExistencia(tiendaId, consulta.existente!.id);
        }
        return;
      }
      await _prepararFormulario(limpio, consulta.sugerencia);
      if (!mounted) return;
      setState(() {
        _consulta = consulta;
        _paso = _Paso.nuevo;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _paso = _Paso.esperando;
        _error = _textoError(e);
      });
    }
  }

  Future<void> _prepararFormulario(
    String codigo,
    SugerenciaProducto? sugerencia,
  ) async {
    _nombreCtrl.text = sugerencia?.nombreConPresentacion ?? '';
    _codigoInternoCtrl.text = codigo.length <= 40 ? codigo : '';
    _precioCtrl.clear();
    _costoCtrl.clear();
    _existenciaCtrl.clear();
    _precioEditadoAMano = false;
    _imagenUrl = sugerencia?.imagenUrl;
    _fotoBytes = null;
    _fotoNombre = null;
    _fotosExtra.clear();
    _textoDetectado = const [];
    _avisoIa = null;
    _leyendoTexto = false;
    _marcaSugeridaSinCoincidencia = null;
    _marcaPorCrear = null;
    _categoriaPorCrear = null;

    final marcaSugerida = sugerencia?.marca;
    if (marcaSugerida == null) return;
    List<OpcionCatalogo> marcas;
    try {
      marcas = await ref.read(marcasActivasProvider.future);
    } catch (_) {
      return;
    }
    final coincidencia = buscarOpcionPorNombre(marcas, marcaSugerida);
    if (coincidencia != null) {
      _marcaId = coincidencia.id;
    } else {
      _marcaSugeridaSinCoincidencia = marcaSugerida;
    }
  }

  /// Cámara o galería (fotos descargadas del catálogo del proveedor, de
  /// WhatsApp, etc.). Se reduce a 1200 px / calidad 80 para quedar muy por
  /// debajo del límite de 2 MB del backend. `null` si se canceló o falló.
  Future<({Uint8List bytes, String nombre, String ruta})?> _elegirFoto(
    ImageSource origen,
  ) async {
    XFile? archivo;
    try {
      archivo = await ImagePicker().pickImage(
        source: origen,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 80,
      );
    } on PlatformException catch (e) {
      if (mounted) {
        setState(
          () => _error = origen == ImageSource.camera
              ? 'No se pudo abrir la cámara (${e.code}). Revisa el permiso de cámara.'
              : 'No se pudo abrir la galería (${e.code}).',
        );
      }
      return null;
    }
    if (archivo == null) return null;
    final bytes = await archivo.readAsBytes();
    if (bytes.length > _maxBytesFoto) {
      if (mounted) {
        setState(() => _error = 'La imagen supera 2 MB — elige otra.');
      }
      return null;
    }
    return (bytes: bytes, nombre: archivo.name, ruta: archivo.path);
  }

  Future<void> _elegirFotoNuevo(ImageSource origen) async {
    final foto = await _elegirFoto(origen);
    if (foto == null || !mounted) return;
    setState(() {
      _fotoBytes = foto.bytes;
      _fotoNombre = foto.nombre;
      _imagenUrl = null;
      _error = null;
    });
    await _leerTextoDeFoto(foto.ruta);
  }

  /// OCR en el dispositivo sobre la foto recién elegida: las líneas
  /// detectadas se ofrecen como chips para llenar nombre/marca de un toque.
  Future<void> _leerTextoDeFoto(String ruta) async {
    if (!_lector.disponible) return;
    setState(() {
      _leyendoTexto = true;
      _textoDetectado = const [];
    });
    final lineas = await _lector.leer(ruta);
    if (!mounted) return;
    setState(() {
      _leyendoTexto = false;
      _textoDetectado = lineas;
    });
  }

  Future<void> _usarTextoDetectado(String texto) async {
    final limpio = capitalizarSiMayusculas(texto);
    final accion = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                '"$limpio"',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.title),
              title: const Text('Usar como nombre'),
              onTap: () => Navigator.pop(context, 'nombre'),
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Agregar al final del nombre'),
              subtitle: const Text('p. ej. la presentación: "70g"'),
              onTap: () => Navigator.pop(context, 'agregar'),
            ),
            ListTile(
              leading: const Icon(Icons.sell_outlined),
              title: const Text('Usar como marca'),
              onTap: () => Navigator.pop(context, 'marca'),
            ),
          ],
        ),
      ),
    );
    if (accion == null || !mounted) return;
    switch (accion) {
      case 'nombre':
        _nombreCtrl.text = limpio;
      case 'agregar':
        final actual = _nombreCtrl.text.trim();
        _nombreCtrl.text = actual.isEmpty ? limpio : '$actual $limpio';
      case 'marca':
        final marcas = ref.read(marcasActivasProvider).value ?? const [];
        final existente = buscarOpcionPorNombre(marcas, limpio);
        setState(() {
          if (existente != null) {
            _marcaId = existente.id;
            _marcaSugeridaSinCoincidencia = null;
            _marcaPorCrear = null;
          } else {
            // Reusa el aviso "Marca sugerida… (no existe) [Crear marca]".
            // La elección manual reemplaza una marca nueva propuesta por la IA.
            _marcaSugeridaSinCoincidencia = limpio;
            _marcaPorCrear = null;
          }
        });
    }
  }

  /// Producto ya existente sin imagen: se sube en el momento.
  Future<void> _subirFotoExistente(
    int tiendaId,
    ProductoExistente p,
    ImageSource origen,
  ) async {
    final foto = await _elegirFoto(origen);
    if (foto == null || !mounted) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ref
          .read(altaRapidaApiProvider)
          .subirImagen(
            productoId: p.id,
            bytes: foto.bytes,
            nombreArchivo: foto.nombre,
          );
      if (!mounted) return;
      ref.invalidate(catalogoProvider(tiendaId));
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Foto de "${p.nombre}" guardada.')),
      );
      await _consultar(tiendaId, _codigoActual);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = _textoError(e);
      });
    }
  }

  void _siguiente(int tiendaId) {
    setState(() {
      _paso = _Paso.esperando;
      _consulta = null;
      _error = null;
      _codigoCtrl.clear();
    });
    if (_ultimoFueCamara) {
      _abrirCamara(tiendaId);
    } else {
      _codigoFocus.requestFocus();
    }
  }

  Future<void> _guardar(int tiendaId) async {
    final nombre = _nombreCtrl.text.trim();
    final codigoInterno = _codigoInternoCtrl.text.trim();
    final textoPrecio = _precioCtrl.text.trim();
    final precio = textoPrecio.isEmpty ? null : parseDecimalInput(textoPrecio);

    String? error;
    if (nombre.isEmpty) {
      error = 'Escribe el nombre del producto.';
    } else if (codigoInterno.isEmpty) {
      error = 'El código interno es obligatorio.';
    } else if ((_categoriaId == null && _categoriaPorCrear == null) ||
        (_marcaId == null && _marcaPorCrear == null) ||
        _unidadId == null) {
      error = 'Elige categoría, marca y unidad de medida.';
    } else if (textoPrecio.isNotEmpty &&
        (precio == null || precio < Decimal.zero)) {
      error = 'El precio no es válido.';
    }
    final existencia = validarExistenciaInicial(
      cantidadTexto: _existenciaCtrl.text,
      costoTexto: _costoCtrl.text,
      tienePrecio: precio != null,
    );
    error ??= existencia.error;
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final api = ref.read(altaRapidaApiProvider);
      // Primero la categoría/marca que propuso la IA (si hay). Quedan
      // elegidas en el estado: si luego falla crear el producto, reintentar
      // no las duplica.
      final categoriaId = await _asegurarCategoria(api);
      final marca = await _asegurarMarca(api);
      final productoId = await api.crear(
        codigoInterno: codigoInterno,
        codigoBarras: _codigoActual,
        nombre: nombre,
        categoriaId: categoriaId,
        marcaId: marca.id,
        unidadMedidaId: _unidadId!,
        tiendaId: tiendaId,
        precioVenta: precio,
        imagenUrl: _fotoBytes == null ? _imagenUrl : null,
        descripcionCorta: descripcionCortaSugerida(
          marca: marca.nombre,
          presentacion: _consulta?.sugerencia?.cantidad,
        ),
      );
      // La foto va en una segunda llamada (multipart). Si falla, el producto
      // ya quedó creado — se avisa y se puede agregar la foto después
      // escaneando el mismo código otra vez.
      String? avisoFoto;
      final fotoBytes = _fotoBytes;
      if (fotoBytes != null) {
        try {
          await api.subirImagen(
            productoId: productoId,
            bytes: fotoBytes,
            nombreArchivo: _fotoNombre ?? 'foto.jpg',
          );
        } on ApiException catch (e) {
          avisoFoto = e.message;
        }
      }
      final avisoFotosExtra = await _subirFotosExtra(productoId);
      final avisoExistencia = await _registrarExistencia(
        tiendaId,
        productoId,
        existencia.valor,
      );
      final copias = esEan13Imprimible(_codigoActual)
          ? int.tryParse(_copiasEtiquetaCtrl.text.trim()) ?? 0
          : 0;
      final avisoEtiqueta = await _imprimirEtiquetas(
        EtiquetaProducto(
          nombre: nombre,
          codigoBarras: _codigoActual,
          precio: precio,
        ),
        copias,
      );
      if (!mounted) return;
      ref.invalidate(catalogoProvider(tiendaId));
      _creadosEnSesion++;
      final avisos = [
        if (avisoFoto != null)
          'La foto no se subió: $avisoFoto Escanéalo de nuevo para agregarla.',
        ?avisoFotosExtra,
        ?avisoExistencia,
        ?avisoEtiqueta,
      ];
      final base = precio == null
          ? '"$nombre" creado (sin precio: no aparecerá en el POS).'
          : '"$nombre" creado con precio Q $precio'
                '${existencia.valor != null && avisoExistencia == null ? ' y existencia ${existencia.valor!.cantidad}' : ''}.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text([base, ...avisos].join(' ')),
          duration: Duration(seconds: avisos.isEmpty ? 2 : 8),
        ),
      );
      setState(() => _guardando = false);
      _siguiente(tiendaId);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = _textoError(e);
      });
    }
  }

  /// Mensaje del error + detalle técnico cuando ayuda a diagnosticar (red,
  /// servidor caído, error inesperado). Los de negocio (400/409, p. ej.
  /// "código de barras duplicado") ya son claros y van sin detalle.
  String _textoError(ApiException e) {
    final status = e.status;
    final diagnosticable = e.isNetworkError || status == null || status >= 500;
    final detalle = e.detalle;
    if (!diagnosticable || detalle == null) return e.message;
    return '${e.message}\nDetalle: $detalle';
  }

  /// Crea la categoría propuesta por la IA (si hay) y la deja elegida. Si ya
  /// existe con ese nombre (409: la creó alguien más mientras tanto), reusa
  /// la existente en vez de fallar.
  Future<int> _asegurarCategoria(AltaRapidaApi api) async {
    final nombre = _categoriaPorCrear;
    if (nombre == null) return _categoriaId!;
    int id;
    try {
      id = await api.crearCategoria(nombre);
    } on ApiException catch (e) {
      if (e.status != 409) rethrow;
      ref.invalidate(categoriasProvider);
      final existentes = await ref.read(categoriasProvider.future);
      final igual = existentes
          .where((c) => mismoNombreCatalogo(c.nombre, nombre))
          .firstOrNull;
      if (igual == null) rethrow;
      id = igual.id;
    }
    ref.invalidate(categoriasProvider);
    if (mounted) {
      setState(() {
        _categoriaId = id;
        _categoriaPorCrear = null;
      });
    }
    return id;
  }

  /// Igual que [_asegurarCategoria], para la marca. Devuelve también el
  /// nombre (para la descripción corta): la lista de marcas recién
  /// invalidada todavía no lo trae.
  Future<({int id, String? nombre})> _asegurarMarca(AltaRapidaApi api) async {
    final nombre = _marcaPorCrear;
    if (nombre == null) return (id: _marcaId!, nombre: _nombreMarcaElegida());
    OpcionCatalogo marca;
    try {
      marca = await api.crearMarca(nombre);
    } on ApiException catch (e) {
      if (e.status != 409) rethrow;
      ref.invalidate(marcasActivasProvider);
      final existentes = await ref.read(marcasActivasProvider.future);
      final igual = existentes
          .where((m) => mismoNombreCatalogo(m.nombre, nombre))
          .firstOrNull;
      if (igual == null) rethrow;
      marca = igual;
    }
    ref.invalidate(marcasActivasProvider);
    if (mounted) {
      setState(() {
        _marcaId = marca.id;
        _marcaPorCrear = null;
      });
    }
    return (id: marca.id, nombre: marca.nombre);
  }

  String? _nombreMarcaElegida() {
    final marcas = ref.read(marcasActivasProvider).value ?? const [];
    for (final m in marcas) {
      if (m.id == _marcaId) return m.nombre;
    }
    return null;
  }

  /// Segundo paso del alta: el producto YA quedó creado/asignado. Si esto
  /// falla no se deshace nada — se devuelve el aviso para mostrarlo; la
  /// existencia se registra después con un ajuste de inventario.
  Future<String?> _registrarExistencia(
    int tiendaId,
    int productoId,
    ExistenciaInicial? existencia,
  ) async {
    if (existencia == null) return null;
    try {
      await ref
          .read(altaRapidaApiProvider)
          .registrarExistenciaInicial(
            tiendaId: tiendaId,
            productoId: productoId,
            cantidad: existencia.cantidad,
            costoUnitario: existencia.costo,
          );
      return null;
    } on ApiException catch (e) {
      return 'La existencia NO se registró (${e.message}); '
          'regístrala con un ajuste de inventario.';
    }
  }

  Future<void> _asignarExistente(int tiendaId, ProductoExistente p) async {
    final precio = parseDecimalInput(_precioAsignarCtrl.text);
    if (precio == null || precio < Decimal.zero) {
      setState(() => _error = 'Escribe un precio válido.');
      return;
    }
    final existencia = validarExistenciaInicial(
      cantidadTexto: _existenciaAsignarCtrl.text,
      costoTexto: _costoAsignarCtrl.text,
      tienePrecio: true,
    );
    if (existencia.error != null) {
      setState(() => _error = existencia.error);
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ref
          .read(altaRapidaApiProvider)
          .asignarATienda(
            productoId: p.id,
            tiendaId: tiendaId,
            precioVenta: precio,
          );
      final avisoExistencia = await _registrarExistencia(
        tiendaId,
        p.id,
        existencia.valor,
      );
      if (!mounted) return;
      ref.invalidate(catalogoProvider(tiendaId));
      final base =
          '"${p.nombre}" asignado con precio Q $precio'
          '${existencia.valor != null && avisoExistencia == null ? ' y existencia ${existencia.valor!.cantidad}' : ''}.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            avisoExistencia == null ? base : '$base $avisoExistencia',
          ),
          duration: Duration(seconds: avisoExistencia == null ? 2 : 8),
        ),
      );
      setState(() => _guardando = false);
      _siguiente(tiendaId);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = _textoError(e);
      });
    }
  }

  /// Diálogo con uno o más campos de texto obligatorios. Devuelve los valores
  /// (recortados) o `null` si se canceló.
  Future<List<String>?> _pedirCampos(
    String titulo,
    List<({String etiqueta, int max, String inicial})> campos,
  ) async {
    final ctrls = [
      for (final c in campos) TextEditingController(text: c.inicial),
    ];
    final resultado = await showDialog<List<String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titulo),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < campos.length; i++)
              TextField(
                controller: ctrls[i],
                autofocus: i == 0,
                maxLength: campos[i].max,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: campos[i].etiqueta),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final valores = [for (final c in ctrls) c.text.trim()];
              if (valores.any((v) => v.isEmpty)) return;
              Navigator.pop(context, valores);
            },
            child: const Text('Crear'),
          ),
        ],
      ),
    );
    for (final c in ctrls) {
      c.dispose();
    }
    return resultado;
  }

  /// Crea en el backend y, si sale bien, recarga la lista y deja elegido lo
  /// nuevo. Un error (p. ej. nombre duplicado, 409) se muestra arriba.
  Future<void> _crearYElegir(Future<void> Function() accion) async {
    try {
      await accion();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = _textoError(e));
    }
  }

  Future<void> _crearCategoria() async {
    final valores = await _pedirCampos('Nueva categoría', [
      (etiqueta: 'Nombre de la categoría', max: 100, inicial: ''),
    ]);
    if (valores == null || !mounted) return;
    await _crearYElegir(() async {
      final id = await ref
          .read(altaRapidaApiProvider)
          .crearCategoria(valores[0]);
      if (!mounted) return;
      ref.invalidate(categoriasProvider);
      setState(() {
        _categoriaId = id;
        _categoriaPorCrear = null;
        _error = null;
      });
    });
  }

  Future<void> _crearMarca([String sugerida = '']) async {
    final valores = await _pedirCampos('Nueva marca', [
      (etiqueta: 'Nombre de la marca', max: 100, inicial: sugerida),
    ]);
    if (valores == null || !mounted) return;
    await _crearYElegir(() async {
      final marca = await ref
          .read(altaRapidaApiProvider)
          .crearMarca(valores[0]);
      if (!mounted) return;
      ref.invalidate(marcasActivasProvider);
      setState(() {
        _marcaId = marca.id;
        _marcaSugeridaSinCoincidencia = null;
        _marcaPorCrear = null;
        _error = null;
      });
    });
  }

  Future<void> _crearUnidad() async {
    final valores = await _pedirCampos('Nueva unidad de medida', [
      (etiqueta: 'Nombre (p. ej. Libra)', max: 60, inicial: ''),
      (etiqueta: 'Abreviación (p. ej. lb)', max: 10, inicial: ''),
    ]);
    if (valores == null || !mounted) return;
    await _crearYElegir(() async {
      final unidad = await ref
          .read(altaRapidaApiProvider)
          .crearUnidad(valores[0], valores[1]);
      if (!mounted) return;
      ref.invalidate(unidadesActivasProvider);
      setState(() {
        _unidadId = unidad.id;
        _error = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tiendaId = ref.watch(tiendaActivaProvider);
    if (tiendaId == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: colors.bg,
      appBar: AppBar(
        backgroundColor: colors.brand,
        foregroundColor: Colors.white,
        title: const TituloConTienda('Alta rápida de productos'),
        actions: [
          if (_creadosEnSesion > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(child: Text('$_creadosEnSesion creados')),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _codigoCtrl,
                focusNode: _codigoFocus,
                autofocus: true,
                enabled: _paso != _Paso.consultando && !_guardando,
                decoration: InputDecoration(
                  hintText: 'Escanea o escribe el código de barras',
                  prefixIcon: const Icon(Icons.qr_code),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.qr_code_scanner),
                    tooltip: 'Escanear con cámara',
                    onPressed: () => _abrirCamara(tiendaId),
                  ),
                ),
                textInputAction: TextInputAction.search,
                onSubmitted: (valor) {
                  _ultimoFueCamara = false;
                  _consultar(tiendaId, valor);
                },
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                Text(_error!, style: TextStyle(color: colors.danger)),
                const SizedBox(height: 12),
              ],
              ..._cuerpo(context, colors, tiendaId),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _cuerpo(BuildContext context, AppColors colors, int tiendaId) {
    switch (_paso) {
      case _Paso.esperando:
        return [
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Text(
              'Escanea un producto para empezar.\n'
              'Si el código no existe, se buscan sus datos en Open Food '
              'Facts y solo completas lo que falte.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textMuted),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _generarCodigoInterno,
            icon: const Icon(Icons.qr_code_2),
            label: const Text('Producto sin código de barras'),
          ),
          const SizedBox(height: 4),
          Text(
            'Frutas, verduras, pan, artículos sueltos: se genera un código '
            'interno (20…) que no choca con ningún código de fabricante.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textMuted, fontSize: 12),
          ),
        ];
      case _Paso.consultando:
        return [
          const Padding(
            padding: EdgeInsets.only(top: 32),
            child: Center(child: CircularProgressIndicator()),
          ),
        ];
      case _Paso.existente:
        return _vistaExistente(colors, tiendaId);
      case _Paso.nuevo:
        return _formularioNuevo(colors, tiendaId);
    }
  }

  /// Existencia y costo promedio actuales; el costo promedio (si > 0)
  /// prellena el costo unitario de lo que se va a sumar.
  Future<void> _cargarExistencia(int tiendaId, int productoId) async {
    final inv = await ref
        .read(altaRapidaApiProvider)
        .inventarioActual(tiendaId: tiendaId, productoId: productoId);
    if (!mounted || inv == null || _consulta?.existente?.id != productoId) {
      return;
    }
    setState(() => _existenciaActual = inv.existencia);
    if (_costoSumarCtrl.text.trim().isEmpty &&
        inv.costoPromedio > Decimal.zero) {
      _costoSumarCtrl.text = inv.costoPromedio.toString();
    }
  }

  List<Widget> _bloqueSumarExistencia(
    AppColors colors,
    int tiendaId,
    ProductoExistente p,
  ) {
    final actual = _existenciaActual;
    final aSumar = int.tryParse(_sumarCtrl.text.trim());
    return [
      Text(
        actual == null
            ? 'Existencia actual: …'
            : 'Existencia actual: $actual unidades',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _sumarCtrl,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: 'Unidades a agregar',
          prefixText: '+ ',
          helperText: actual != null && aSumar != null && aSumar > 0
              ? 'Quedarán ${actual + Decimal.fromInt(aSumar)} unidades'
              : null,
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _costoSumarCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Costo unitario de lo que agregas',
          prefixText: 'Q ',
          helperText: 'Prellenado con el costo promedio actual.',
        ),
      ),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed: _guardando ? null : () => _sumarExistencia(tiendaId, p),
        icon: const Icon(Icons.add),
        label: const Text('Agregar a la existencia'),
      ),
      const SizedBox(height: 8),
    ];
  }

  /// Ajuste positivo (mismas reglas que la existencia inicial: entero > 0,
  /// costo obligatorio ≤ 2 decimales). Tras guardar pasa al siguiente
  /// escaneo, como el resto del alta rápida.
  Future<void> _sumarExistencia(int tiendaId, ProductoExistente p) async {
    if (_sumarCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Escribe cuántas unidades agregar.');
      return;
    }
    final validacion = validarExistenciaInicial(
      cantidadTexto: _sumarCtrl.text,
      costoTexto: _costoSumarCtrl.text,
      tienePrecio: true,
    );
    final valor = validacion.valor;
    if (validacion.error != null || valor == null) {
      setState(() => _error = validacion.error);
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await ref
          .read(altaRapidaApiProvider)
          .registrarExistenciaInicial(
            tiendaId: tiendaId,
            productoId: p.id,
            cantidad: valor.cantidad,
            costoUnitario: valor.costo,
          );
      if (!mounted) return;
      ref.invalidate(catalogoProvider(tiendaId));
      final actual = _existenciaActual;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Se agregaron ${valor.cantidad} a "${p.nombre}"'
            '${actual == null ? '' : ' — existencia: ${actual + valor.cantidad}'}.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      setState(() => _guardando = false);
      _siguiente(tiendaId);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = _textoError(e);
      });
    }
  }

  List<Widget> _vistaExistente(AppColors colors, int tiendaId) {
    final consulta = _consulta!;
    final p = consulta.existente!;
    final precio = consulta.precioVentaTienda;
    final puedeAsignar =
        ref.watch(authNotifierProvider).value?.can('PRODUCTOS_EDITAR') ?? false;
    final puedeAjustarInventario =
        ref.watch(authNotifierProvider).value?.can('INVENTARIO_AJUSTAR') ??
        false;
    return [
      Card(
        child: ListTile(
          leading: _miniatura(p.imagenUrl, titulo: p.nombre, productoId: p.id),
          title: Text(p.nombre),
          subtitle: Text(
            'Ya existe · código ${p.codigoInterno}'
            '${p.activo ? '' : ' · INACTIVO'}',
          ),
          trailing: precio == null
              ? null
              : Text(
                  'Q $precio',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),
        ),
      ),
      const SizedBox(height: 12),
      if (precio == null) ...[
        Text(
          'Este producto no está asignado a esta tienda — no aparece en el POS.',
          style: TextStyle(color: colors.pending),
        ),
        if (puedeAsignar) ...[
          ..._sugerenciasExistente(colors),
          const SizedBox(height: 8),
          TextField(
            controller: _precioAsignarCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Precio de venta en esta tienda',
              prefixText: 'Q ',
            ),
          ),
          if (puedeAjustarInventario) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _costoAsignarCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Costo unitario (obligatorio si hay existencia)',
                prefixText: 'Q ',
              ),
            ),
            const SizedBox(height: 12),
            _campoExistencia(_existenciaAsignarCtrl),
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _guardando ? null : () => _asignarExistente(tiendaId, p),
            child: const Text('Asignar a esta tienda'),
          ),
        ],
        const SizedBox(height: 8),
      ],
      if (precio != null && puedeAjustarInventario)
        ..._bloqueSumarExistencia(colors, tiendaId, p),
      if (p.imagenUrl == null && puedeAsignar) ...[
        Text(
          'Este producto no tiene foto.',
          style: TextStyle(color: colors.textMuted),
        ),
        const SizedBox(height: 4),
        _botonesFoto(
          (origen) => _subirFotoExistente(tiendaId, p, origen),
          etiquetaCamara: 'Tomar foto',
        ),
        const SizedBox(height: 8),
      ] else if (p.imagenUrl != null && puedeAsignar) ...[
        Text(
          'Agregar otra foto (hasta $maxFotosPorProducto en total) — toca la '
          'miniatura de arriba para verlas todas:',
          style: TextStyle(color: colors.textMuted),
        ),
        const SizedBox(height: 4),
        _botonesFoto(
          (origen) => _agregarFotoExistente(p, origen),
          etiquetaCamara: 'Tomar foto',
        ),
        const SizedBox(height: 8),
      ],
      if (esEan13Imprimible(_codigoActual)) ...[
        OutlinedButton.icon(
          onPressed: _guardando ? null : () => _imprimirEtiquetaExistente(p),
          icon: const Icon(Icons.print_outlined),
          label: const Text('Imprimir etiqueta'),
        ),
        const SizedBox(height: 8),
      ],
      OutlinedButton.icon(
        onPressed: _guardando ? null : () => _siguiente(tiendaId),
        icon: const Icon(Icons.skip_next),
        label: const Text('Escanear siguiente'),
      ),
    ];
  }

  /// Chips tocables que llenan el precio: uno por tienda del grupo que ya
  /// vende el producto y, si hay, uno por último costo + margen.
  List<Widget> _sugerenciasExistente(AppColors colors) {
    final consulta = _consulta;
    if (consulta == null) return const [];
    final costo = _ultimoCosto;
    final chips = <Widget>[
      for (final p in consulta.preciosGrupo)
        ActionChip(
          avatar: const Icon(Icons.storefront_outlined, size: 18),
          label: Text('${p.tiendaNombre}: Q ${p.precioVenta}'),
          onPressed: () => _precioAsignarCtrl.text = p.precioVenta.toString(),
        ),
      if (costo != null)
        ActionChip(
          avatar: const Icon(Icons.local_shipping_outlined, size: 18),
          label: Text(
            'Costo Q $costo + ${_porcentaje(consulta.margenSugerido)} = '
            'Q ${precioSugeridoDesdeCosto(costo, consulta.margenSugerido)}',
          ),
          onPressed: () => _precioAsignarCtrl.text = precioSugeridoDesdeCosto(
            costo,
            consulta.margenSugerido,
          ).toString(),
        ),
    ];
    if (chips.isEmpty) return const [];
    return [
      const SizedBox(height: 8),
      Text('Precio sugerido:', style: TextStyle(color: colors.textMuted)),
      const SizedBox(height: 4),
      Wrap(spacing: 8, runSpacing: 4, children: chips),
    ];
  }

  /// Botón "Llenar con IA" (solo con foto propia y servidor configurado) y,
  /// tras usarlo, el aviso de que los datos son sugeridos.
  List<Widget> _bloqueIa(AppColors colors) {
    final disponible = ref.watch(analisisFotoDisponibleProvider).value ?? false;
    if (!disponible || _fotoBytes == null) return const [];
    return [
      const SizedBox(height: 8),
      FilledButton.tonalIcon(
        onPressed: _analizandoIa || _guardando ? null : _analizarConIa,
        icon: _analizandoIa
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.auto_awesome),
        label: Text(
          _analizandoIa ? 'Analizando la foto…' : 'Llenar con IA (ChatGPT)',
        ),
      ),
      if (_avisoIa != null) ...[
        const SizedBox(height: 4),
        Text(_avisoIa!, style: TextStyle(color: colors.success, fontSize: 12)),
      ],
    ];
  }

  /// Manda la foto a ChatGPT (vía backend) y llena nombre, marca, categoría
  /// y unidad con lo que devuelva. Solo sobrescribe lo que la IA trajo; lo
  /// demás queda como estaba. El usuario siempre revisa antes de guardar.
  Future<void> _analizarConIa() async {
    final bytes = _fotoBytes;
    if (bytes == null) return;
    setState(() {
      _analizandoIa = true;
      _error = null;
      _avisoIa = null;
    });
    try {
      final r = await ref
          .read(altaRapidaApiProvider)
          .analizarFoto(bytes: bytes, nombreArchivo: _fotoNombre ?? 'foto.jpg');
      if (!mounted) return;
      final nombre = r.nombreConPresentacion;
      if (nombre != null) _nombreCtrl.text = nombre;
      final sesion = ref.read(authNotifierProvider).value;
      final puedeCrearMarca = sesion?.can('MARCAS_CREAR') ?? false;
      final puedeCrearCategoria = sesion?.can('CATEGORIAS_CREAR') ?? false;
      final categoriaNueva = r.categoriaNueva;
      setState(() {
        _analizandoIa = false;
        if (r.marcaId != null) {
          _marcaId = r.marcaId;
          _marcaSugeridaSinCoincidencia = null;
          _marcaPorCrear = null;
        } else if (r.marca != null) {
          if (puedeCrearMarca) {
            // Queda elegida como "Nueva: …"; se crea al guardar. Se suelta
            // la marca "pegajosa" del producto anterior.
            _marcaId = null;
            _marcaPorCrear = r.marca;
            _marcaSugeridaSinCoincidencia = null;
          } else {
            // Sin permiso: solo el aviso "Marca sugerida… (no existe)".
            _marcaSugeridaSinCoincidencia = r.marca;
          }
        }
        if (r.categoriaId != null) {
          _categoriaId = r.categoriaId;
          _categoriaPorCrear = null;
        } else if (categoriaNueva != null && puedeCrearCategoria) {
          _categoriaId = null;
          _categoriaPorCrear = categoriaNueva;
        }
        if (r.unidadMedidaId != null) _unidadId = r.unidadMedidaId;
        _avisoIa =
            'Datos sugeridos por ${r.fuente ?? 'la IA'} — revísalos antes '
            'de guardar.'
            '${categoriaNueva != null && !puedeCrearCategoria ? ' Categoría sugerida: "$categoriaNueva" (no existe; elige una o pide que la creen).' : ''}';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _analizandoIa = false;
        _error = _textoError(e);
      });
    }
  }

  List<Widget> _bloqueTextoDetectado(AppColors colors) {
    if (_leyendoTexto) {
      return [
        const SizedBox(height: 8),
        Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8),
            Text(
              'Leyendo el texto de la foto…',
              style: TextStyle(color: colors.textMuted),
            ),
          ],
        ),
      ];
    }
    if (_textoDetectado.isEmpty) return const [];
    return [
      const SizedBox(height: 8),
      Text(
        'Texto detectado en la foto — toca para usar:',
        style: TextStyle(color: colors.textMuted, fontSize: 12),
      ),
      const SizedBox(height: 4),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final t in _textoDetectado)
            ActionChip(
              label: Text(
                capitalizarSiMayusculas(t),
                overflow: TextOverflow.ellipsis,
              ),
              onPressed: () => _usarTextoDetectado(t),
            ),
        ],
      ),
    ];
  }

  Widget _campoExistencia(TextEditingController controller) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: const InputDecoration(
        labelText: 'Existencia inicial (opcional)',
        suffixText: 'unidades',
        helperMaxLines: 2,
        helperText:
            'Lo que hay hoy en la tienda. Se registra como ajuste de '
            'inventario con el costo de arriba.',
      ),
    );
  }

  Widget _botonesFoto(
    ValueChanged<ImageSource> alElegir, {
    required String etiquetaCamara,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        OutlinedButton.icon(
          onPressed: _guardando ? null : () => alElegir(ImageSource.camera),
          icon: const Icon(Icons.photo_camera_outlined),
          label: Text(etiquetaCamara),
        ),
        OutlinedButton.icon(
          onPressed: _guardando ? null : () => alElegir(ImageSource.gallery),
          icon: const Icon(Icons.photo_library_outlined),
          label: const Text('Elegir de galería'),
        ),
      ],
    );
  }

  /// Foto del producto nuevo: la propia (cámara/galería) tiene prioridad
  /// sobre la sugerida por Open Food Facts; sin ninguna, se ofrecen ambos
  /// orígenes.
  Widget _bloqueFoto(AppColors colors, bool puedeSubirFoto) {
    final fotoBytes = _fotoBytes;
    final Widget? vista = fotoBytes != null
        ? _conZoom(
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                fotoBytes,
                width: 72,
                height: 72,
                fit: BoxFit.cover,
              ),
            ),
            // Abre la galería local en la principal (índice -1 + 1 = 0).
            () => _verFotosLocales(-1),
          )
        : _imagenUrl != null
        ? _miniatura(_imagenUrl, tamano: 72)
        : null;

    if (vista == null) {
      if (!puedeSubirFoto) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sin foto. Puedes tomarla o elegir una imagen ya guardada '
            '(catálogo del proveedor, WhatsApp…).',
            style: TextStyle(color: colors.textMuted),
          ),
          const SizedBox(height: 4),
          _botonesFoto(_elegirFotoNuevo, etiquetaCamara: 'Tomar foto'),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            vista,
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                spacing: 4,
                children: [
                  if (puedeSubirFoto)
                    TextButton.icon(
                      onPressed: _guardando
                          ? null
                          : () => _elegirFotoNuevo(ImageSource.gallery),
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Cambiar'),
                    ),
                  TextButton.icon(
                    onPressed: _guardando
                        ? null
                        : () => setState(() {
                            _imagenUrl = null;
                            _fotoBytes = null;
                            _fotoNombre = null;
                            _textoDetectado = const [];
                            _avisoIa = null;
                          }),
                    icon: const Icon(Icons.close),
                    label: const Text('Quitar'),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (puedeSubirFoto) ..._bloqueFotosExtra(colors),
      ],
    );
  }

  /// Fila de fotos adicionales del producto nuevo (con zoom y quitar) y los
  /// botones para agregar otra mientras haya cupo.
  List<Widget> _bloqueFotosExtra(AppColors colors) {
    final total = 1 + _fotosExtra.length;
    return [
      const SizedBox(height: 8),
      Text(
        _fotosExtra.isEmpty
            ? '¿Más fotos? Opcional, hasta $maxFotosPorProducto en total '
                  '(p. ej. el reverso o la presentación).'
            : 'Fotos: $total de $maxFotosPorProducto.',
        style: TextStyle(color: colors.textMuted, fontSize: 12),
      ),
      if (_fotosExtra.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (var i = 0; i < _fotosExtra.length; i++)
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _conZoom(
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        _fotosExtra[i].bytes,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                      ),
                    ),
                    () => _verFotosLocales(i),
                  ),
                  Positioned(
                    top: -10,
                    right: -10,
                    child: IconButton.filledTonal(
                      visualDensity: VisualDensity.compact,
                      iconSize: 14,
                      tooltip: 'Quitar foto',
                      onPressed: _guardando
                          ? null
                          : () => setState(() => _fotosExtra.removeAt(i)),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
      if (total < maxFotosPorProducto) ...[
        const SizedBox(height: 4),
        _botonesFoto(_agregarFotoExtra, etiquetaCamara: 'Otra foto'),
      ],
    ];
  }

  Future<void> _agregarFotoExtra(ImageSource origen) async {
    final foto = await _elegirFoto(origen);
    if (foto == null || !mounted) return;
    setState(() {
      _fotosExtra.add((bytes: foto.bytes, nombre: foto.nombre));
      _error = null;
    });
  }

  /// Galería local del producto nuevo (principal propia o sugerida + las
  /// adicionales, aún sin subir), abierta en la adicional [indiceExtra].
  void _verFotosLocales(int indiceExtra) {
    final principalBytes = _fotoBytes;
    final principalUrl = Environment.resolverImagenUrl(_imagenUrl);
    final hayPrincipal = principalBytes != null || principalUrl != null;
    final fotos = [
      if (principalBytes != null)
        FotoVisor.bytes(principalBytes)
      else if (principalUrl != null)
        FotoVisor.url(principalUrl),
      for (final f in _fotosExtra) FotoVisor.bytes(f.bytes),
    ];
    mostrarGaleria(
      context,
      fotos: fotos,
      inicial: indiceExtra + (hayPrincipal ? 1 : 0),
      titulo: _nombreCtrl.text.trim().isEmpty ? null : _nombreCtrl.text.trim(),
    );
  }

  /// Sube las fotos adicionales del producto recién creado, en orden. Un
  /// fallo no deshace nada: el producto ya existe y se avisa cuántas faltan.
  Future<String?> _subirFotosExtra(int productoId) async {
    if (_fotosExtra.isEmpty) return null;
    final api = ref.read(imagenesProductoApiProvider);
    var fallidas = 0;
    for (final foto in List.of(_fotosExtra)) {
      try {
        await api.agregar(
          productoId: productoId,
          bytes: foto.bytes,
          nombreArchivo: foto.nombre,
        );
      } on ApiException {
        fallidas++;
      }
    }
    if (fallidas == 0) return null;
    return '$fallidas foto(s) adicional(es) no se subieron; agrégalas '
        'escaneando el producto de nuevo.';
  }

  /// Producto ya existente con foto: agrega otra a su galería.
  Future<void> _agregarFotoExistente(
    ProductoExistente p,
    ImageSource origen,
  ) async {
    final foto = await _elegirFoto(origen);
    if (foto == null || !mounted) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final galeria = await ref
          .read(imagenesProductoApiProvider)
          .agregar(
            productoId: p.id,
            bytes: foto.bytes,
            nombreArchivo: foto.nombre,
          );
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Foto agregada a "${p.nombre}" (${galeria.length} de '
            '$maxFotosPorProducto).',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = _textoError(e);
      });
    }
  }

  List<Widget> _formularioNuevo(AppColors colors, int tiendaId) {
    final sugerencia = _consulta?.sugerencia;
    final categorias = ref.watch(categoriasProvider);
    final marcas = ref.watch(marcasActivasProvider);
    final unidades = ref.watch(unidadesActivasProvider);
    final sesion = ref.watch(authNotifierProvider).value;
    final puedeCrearMarca = sesion?.can('MARCAS_CREAR') ?? false;
    final puedeCrearCategoria = sesion?.can('CATEGORIAS_CREAR') ?? false;
    final puedeCrearUnidad = sesion?.can('UNIDADES_MEDIDA_CREAR') ?? false;
    final puedeAjustarInventario = sesion?.can('INVENTARIO_AJUSTAR') ?? false;
    // La foto se sube con `POST /productos/{id}/imagen`, que exige PRODUCTOS_EDITAR.
    final puedeSubirFoto = sesion?.can('PRODUCTOS_EDITAR') ?? false;

    return [
      Row(
        children: [
          Icon(
            sugerencia == null ? Icons.edit_note : Icons.auto_awesome,
            color: sugerencia == null ? colors.textMuted : colors.success,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _codigoGenerado
                  ? 'Producto sin código de barras. Código interno generado: '
                        '$_codigoActual — imprime la etiqueta si lo vas a '
                        'escanear en caja.'
                  : sugerencia == null
                  ? 'Producto nuevo ($_codigoActual). No se encontraron datos '
                        'públicos: completa el formulario.'
                  : 'Producto nuevo ($_codigoActual). Datos precargados de '
                        '${sugerencia.fuente ?? 'catálogo externo'} — revísalos.',
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      _bloqueFoto(colors, puedeSubirFoto),
      ..._bloqueIa(colors),
      ..._bloqueTextoDetectado(colors),
      const SizedBox(height: 12),
      TextField(
        controller: _nombreCtrl,
        maxLength: 150,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Nombre *'),
      ),
      const SizedBox(height: 8),
      _selector<Categoria>(
        etiqueta: 'Categoría *',
        datos: categorias,
        valor: _categoriaId,
        id: (c) => c.id,
        nombre: (c) => c.nombre,
        alCambiar: (v) => setState(() {
          _categoriaId = v;
          _categoriaPorCrear = null;
        }),
        alCrear: puedeCrearCategoria ? _crearCategoria : null,
      ),
      if (_categoriaPorCrear != null)
        _avisoPorCrear(
          colors,
          'Nueva categoría: "$_categoriaPorCrear" — se creará al guardar.',
          () => setState(() => _categoriaPorCrear = null),
        ),
      const SizedBox(height: 12),
      _selector<OpcionCatalogo>(
        etiqueta: 'Marca *',
        datos: marcas,
        valor: _marcaId,
        id: (m) => m.id,
        nombre: (m) => m.nombre,
        alCambiar: (v) => setState(() {
          _marcaId = v;
          _marcaPorCrear = null;
        }),
        alCrear: puedeCrearMarca ? _crearMarca : null,
      ),
      if (_marcaPorCrear != null)
        _avisoPorCrear(
          colors,
          'Nueva marca: "$_marcaPorCrear" — se creará al guardar.',
          () => setState(() => _marcaPorCrear = null),
        ),
      if (_marcaSugeridaSinCoincidencia != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Marca sugerida: "$_marcaSugeridaSinCoincidencia" (no existe).',
                style: TextStyle(color: colors.textMuted),
              ),
              if (puedeCrearMarca)
                TextButton(
                  onPressed: () => _crearMarca(_marcaSugeridaSinCoincidencia!),
                  child: const Text('Crear marca'),
                ),
            ],
          ),
        ),
      const SizedBox(height: 12),
      _selector<OpcionCatalogo>(
        etiqueta: 'Unidad de medida *',
        datos: unidades,
        valor: _unidadId,
        id: (u) => u.id,
        nombre: (u) => u.nombre,
        alCambiar: (v) => setState(() => _unidadId = v),
        alCrear: puedeCrearUnidad ? _crearUnidad : null,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _costoCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: puedeAjustarInventario
              ? 'Costo unitario (de la factura)'
              : 'Costo (opcional, de la factura)',
          prefixText: 'Q ',
          helperMaxLines: 2,
          helperText:
              'Calcula el precio con ${_porcentaje(_consulta?.margenSugerido ?? margenSugeridoPorDefecto)} '
              'de margen (redondeado a Q0.25)'
              '${puedeAjustarInventario ? '. Obligatorio si registras existencia.' : '. No se guarda.'}',
        ),
        onChanged: _alCambiarCosto,
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _precioCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          labelText: 'Precio de venta en esta tienda',
          prefixText: 'Q ',
          helperText:
              'Sin precio, el producto se crea pero no aparece en el POS.',
        ),
        onChanged: (_) => _precioEditadoAMano = true,
      ),
      if (puedeAjustarInventario) ...[
        const SizedBox(height: 12),
        _campoExistencia(_existenciaCtrl),
      ],
      const SizedBox(height: 12),
      TextField(
        controller: _codigoInternoCtrl,
        maxLength: 40,
        decoration: const InputDecoration(
          labelText: 'Código interno *',
          helperText: 'Por defecto, el mismo código de barras.',
        ),
      ),
      if (esEan13Imprimible(_codigoActual)) ...[
        const SizedBox(height: 12),
        TextField(
          controller: _copiasEtiquetaCtrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'Etiquetas a imprimir al guardar',
            prefixIcon: const Icon(Icons.print_outlined),
            helperMaxLines: 2,
            helperText: _codigoGenerado
                ? 'Con nombre, precio y código. 0 o vacío = no imprimir '
                      '(p. ej. frutas que se buscan por nombre en caja).'
                : 'Opcional — el producto ya trae su código de fábrica.',
          ),
        ),
      ],
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _guardando ? null : () => _siguiente(tiendaId),
              child: const Text('Omitir'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.primary,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: _guardando ? null : () => _guardar(tiendaId),
              child: _guardando
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Guardar y escanear siguiente'),
            ),
          ),
        ],
      ),
    ];
  }

  /// Línea bajo el selector para una marca/categoría que la IA propuso y se
  /// creará al guardar; "Quitar" la descarta para elegir una existente.
  Widget _avisoPorCrear(AppColors colors, String texto, VoidCallback quitar) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(Icons.auto_awesome, size: 16, color: colors.success),
          const SizedBox(width: 6),
          Expanded(
            child: Text(texto, style: TextStyle(color: colors.success)),
          ),
          TextButton(
            onPressed: _guardando ? null : quitar,
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
  }

  Widget _selector<T>({
    required String etiqueta,
    required AsyncValue<List<T>> datos,
    required int? valor,
    required int Function(T) id,
    required String Function(T) nombre,
    required ValueChanged<int?> alCambiar,
    VoidCallback? alCrear,
  }) {
    final selector = datos.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => Text('No se pudo cargar: $etiqueta'),
      data: (items) {
        // Un id pegajoso que ya no está en la lista (desactivado) no debe
        // romper el dropdown — se trata como "sin elegir".
        final valido = items.any((i) => id(i) == valor) ? valor : null;
        return DropdownButtonFormField<int>(
          key: ValueKey('$etiqueta-$valido'),
          initialValue: valido,
          isExpanded: true,
          decoration: InputDecoration(labelText: etiqueta),
          items: [
            for (final item in items)
              DropdownMenuItem(value: id(item), child: Text(nombre(item))),
          ],
          onChanged: alCambiar,
        );
      },
    );
    if (alCrear == null) return selector;
    return Row(
      children: [
        Expanded(child: selector),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          onPressed: _guardando ? null : alCrear,
          icon: const Icon(Icons.add),
          tooltip: 'Crear ${etiqueta.replaceAll(' *', '').toLowerCase()}',
        ),
      ],
    );
  }

  /// Miniatura de una imagen ya guardada (o sugerida por Open Food Facts);
  /// tocarla la abre en grande con zoom.
  Widget _miniatura(
    String? url, {
    double tamano = 48,
    String? titulo,
    int? productoId,
  }) {
    final resuelta = Environment.resolverImagenUrl(url);
    final placeholder = Icon(Icons.inventory_2_outlined, size: tamano * 0.6);
    if (resuelta == null) {
      return SizedBox(width: tamano, height: tamano, child: placeholder);
    }
    return _conZoom(
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          resuelta,
          width: tamano,
          height: tamano,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => placeholder,
        ),
      ),
      () => productoId == null
          ? mostrarImagenAmpliada(context, url: resuelta, titulo: titulo)
          : mostrarGaleria(
              context,
              fotos: [FotoVisor.url(resuelta)],
              titulo: titulo,
              cargarGaleria: cargarGaleriaProducto(ref, productoId),
            ),
    );
  }

  /// Hace tocable una miniatura para verla en grande, con una lupa en la
  /// esquina para que se note que se puede.
  Widget _conZoom(Widget miniatura, VoidCallback abrir) {
    return Tooltip(
      message: 'Ver en grande',
      child: GestureDetector(
        onTap: abrir,
        child: Stack(
          children: [
            miniatura,
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Icon(Icons.zoom_in, size: 14, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
