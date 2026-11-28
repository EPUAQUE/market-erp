import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../application/impresora_provider.dart';
import '../data/impresora_usb.dart';

/// Configuración de la impresora térmica de tickets de ESTA tablet: elegir
/// el dispositivo USB, textos de encabezado/pie, impresión automática al
/// cobrar, hoja de prueba y reimpresión del último ticket.
class ImpresoraScreen extends ConsumerStatefulWidget {
  const ImpresoraScreen({super.key});

  @override
  ConsumerState<ImpresoraScreen> createState() => _ImpresoraScreenState();
}

class _ImpresoraScreenState extends ConsumerState<ImpresoraScreen> {
  final _encabezadoController = TextEditingController();
  final _pieController = TextEditingController();
  bool _automatico = true;
  bool _cargado = false;
  bool _ocupado = false;
  List<ImpresoraUsb>? _dispositivos;
  ImpresoraUsb? _seleccionada;

  @override
  void initState() {
    super.initState();
    _buscarDispositivos();
  }

  @override
  void dispose() {
    _encabezadoController.dispose();
    _pieController.dispose();
    super.dispose();
  }

  void _cargarConfig(ConfigImpresora config) {
    if (_cargado) return;
    _cargado = true;
    _encabezadoController.text = config.encabezado;
    _pieController.text = config.pie;
    _automatico = config.imprimirAutomatico;
  }

  Future<void> _buscarDispositivos() async {
    setState(() => _dispositivos = null);
    List<ImpresoraUsb> lista;
    try {
      lista = await ref.read(impresoraUsbApiProvider).listar();
    } catch (_) {
      lista = const [];
    }
    final config = await ref.read(configImpresoraProvider.future);
    if (!mounted) return;
    setState(() {
      _dispositivos = lista;
      _seleccionada =
          lista
              .where(
                (d) =>
                    d.vendorId == config.vendorId &&
                    d.productId == config.productId,
              )
              .firstOrNull ??
          _seleccionada;
    });
  }

  Future<void> _guardar({bool avisar = true}) async {
    final config = await ref.read(configImpresoraProvider.future);
    // Si la impresora configurada no está conectada en este momento, se
    // conserva la que ya estaba guardada en vez de borrarla.
    final impresora =
        _seleccionada ??
        (config.tieneImpresora
            ? ImpresoraUsb(
                vendorId: config.vendorId!,
                productId: config.productId!,
                nombre: config.nombre ?? 'Impresora',
              )
            : null);
    await ref
        .read(configImpresoraProvider.notifier)
        .guardar(
          impresora: impresora,
          encabezado: _encabezadoController.text,
          pie: _pieController.text,
          imprimirAutomatico: _automatico,
        );
    if (avisar && mounted) _mensaje('Configuración guardada.');
  }

  Future<void> _ejecutar(Future<void> Function() accion, String exito) async {
    setState(() => _ocupado = true);
    try {
      await _guardar(avisar: false);
      await accion();
      if (mounted) _mensaje(exito);
    } on ImpresoraUsbException catch (e) {
      if (mounted) _mensaje(e.message, error: true);
    } catch (_) {
      if (mounted) _mensaje('No se pudo imprimir.', error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  void _mensaje(String texto, {bool error = false}) {
    final colors = AppColors.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: error ? colors.danger : colors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final configAsync = ref.watch(configImpresoraProvider);
    final ultimoTicket = ref.watch(ultimoTicketProvider);
    final impresion = ref.read(impresionTicketsProvider);

    return Scaffold(
      backgroundColor: colors.bg,
      appBar: AppBar(
        backgroundColor: colors.brand,
        foregroundColor: Colors.white,
        title: const Text('Impresora de tickets'),
      ),
      body: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            const Center(child: Text('No se pudo leer la configuración.')),
        data: (config) {
          _cargarConfig(config);
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (!impresionUsbSoportada)
                Card(
                  color: colors.surface2,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'La impresión USB solo funciona en la tablet Android. '
                      'Aquí puedes revisar los textos, pero no imprimir.',
                    ),
                  ),
                ),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Impresora USB (papel 80 mm)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _buscarDispositivos,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Buscar'),
                  ),
                ],
              ),
              if (config.tieneImpresora)
                Text(
                  'Guardada: ${config.nombre ?? 'Impresora'}',
                  style: TextStyle(color: colors.textMuted),
                ),
              const SizedBox(height: 8),
              if (_dispositivos == null)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: LinearProgressIndicator(),
                )
              else if (_dispositivos!.isEmpty)
                Text(
                  'No se detectó ninguna impresora. Conéctala con el cable '
                  'USB OTG, enciéndela y toca "Buscar".',
                  style: TextStyle(color: colors.textMuted),
                )
              else
                RadioGroup<ImpresoraUsb>(
                  groupValue: _seleccionada,
                  onChanged: (d) => setState(() => _seleccionada = d),
                  child: Column(
                    children: [
                      for (final d in _dispositivos!)
                        RadioListTile<ImpresoraUsb>(
                          value: d,
                          title: Text(d.descripcion),
                          subtitle: Text(
                            'USB ${d.vendorId.toRadixString(16)}:'
                            '${d.productId.toRadixString(16)}'
                            '${d.esImpresora ? ' · impresora' : ''}',
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              TextField(
                controller: _encabezadoController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Encabezado del ticket',
                  hintText:
                      'Nombre del negocio\nNIT 1234567-8\nDirección\nTeléfono',
                  helperText: 'La primera línea sale en letra grande.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _pieController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Pie del ticket',
                  border: OutlineInputBorder(),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Imprimir ticket automáticamente al cobrar'),
                value: _automatico,
                onChanged: (v) => setState(() => _automatico = v),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: colors.primary),
                onPressed: _ocupado ? null : _guardar,
                child: const Text('GUARDAR'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _ocupado || !impresionUsbSoportada
                    ? null
                    : () => _ejecutar(
                        impresion.imprimirPrueba,
                        'Prueba enviada a la impresora.',
                      ),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Imprimir prueba'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed:
                    _ocupado || !impresionUsbSoportada || ultimoTicket == null
                    ? null
                    : () => _ejecutar(
                        () =>
                            impresion.imprimir(ultimoTicket, reimpresion: true),
                        'Ticket reimpreso.',
                      ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(
                  ultimoTicket == null
                      ? 'Reimprimir último ticket (no hay ventas aún)'
                      : 'Reimprimir último ticket',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
