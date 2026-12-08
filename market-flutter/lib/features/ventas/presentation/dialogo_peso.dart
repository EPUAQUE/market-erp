import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../impresion/domain/ticket_venta.dart' show formatoQuetzales;
import '../domain/peso.dart';

enum _UnidadCaptura { libras, onzas }

/// Pide cuánto pesa lo que lleva el cliente (venta por peso). El cajero
/// escribe libras u onzas; siempre devuelve **libras** (las onzas se
/// convierten con [onzasALibras]), que es la unidad de precio e inventario.
/// `null` si cancela.
Future<Decimal?> pedirPeso(
  BuildContext context, {
  required String nombreProducto,
  required Decimal precioPorLibra,
  String unidadAbreviacion = 'lb',
  Decimal? librasIniciales,
}) {
  return showDialog<Decimal>(
    context: context,
    builder: (_) => _DialogoPeso(
      nombreProducto: nombreProducto,
      precioPorLibra: precioPorLibra,
      unidadAbreviacion: unidadAbreviacion,
      librasIniciales: librasIniciales,
    ),
  );
}

class _DialogoPeso extends StatefulWidget {
  const _DialogoPeso({
    required this.nombreProducto,
    required this.precioPorLibra,
    required this.unidadAbreviacion,
    required this.librasIniciales,
  });

  final String nombreProducto;
  final Decimal precioPorLibra;
  final String unidadAbreviacion;
  final Decimal? librasIniciales;

  @override
  State<_DialogoPeso> createState() => _DialogoPesoState();
}

class _DialogoPesoState extends State<_DialogoPeso> {
  late final TextEditingController _controller;
  var _unidad = _UnidadCaptura.libras;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.librasIniciales?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Libras resultantes de lo escrito, o `null` si no es válido.
  Decimal? get _libras {
    final valor = parsearCantidadPeso(_controller.text);
    if (valor == null) return null;
    final libras = _unidad == _UnidadCaptura.onzas
        ? onzasALibras(valor)
        : valor.round(scale: decimalesCantidad);
    return libras > Decimal.zero ? libras : null;
  }

  void _usarRapido(String libras) {
    setState(() {
      _unidad = _UnidadCaptura.libras;
      _controller.text = libras;
    });
  }

  void _cambiarUnidad(_UnidadCaptura nueva) {
    if (nueva == _unidad) return;
    final actual = parsearCantidadPeso(_controller.text);
    setState(() {
      if (actual != null) {
        _controller.text = nueva == _UnidadCaptura.onzas
            ? librasAOnzas(actual).toString()
            : onzasALibras(actual).toString();
      }
      _unidad = nueva;
    });
  }

  void _confirmar() {
    final libras = _libras;
    if (libras != null) Navigator.of(context).pop(libras);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final libras = _libras;
    final unidad = widget.unidadAbreviacion;

    return AlertDialog(
      title: Text(widget.nombreProducto),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${formatoQuetzales(widget.precioPorLibra)} por $unidad',
              style: TextStyle(color: colors.textMuted),
            ),
            const SizedBox(height: 12),
            SegmentedButton<_UnidadCaptura>(
              segments: [
                ButtonSegment(
                  value: _UnidadCaptura.libras,
                  label: Text('Libras ($unidad)'),
                ),
                const ButtonSegment(
                  value: _UnidadCaptura.onzas,
                  label: Text('Onzas (oz)'),
                ),
              ],
              selected: {_unidad},
              onSelectionChanged: (s) => _cambiarUnidad(s.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: InputDecoration(
                labelText: _unidad == _UnidadCaptura.onzas
                    ? 'Peso en onzas'
                    : 'Peso en libras',
                suffixText: _unidad == _UnidadCaptura.onzas ? 'oz' : unidad,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _confirmar(),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final (etiqueta, valor) in const [
                  ('¼ lb', '0.25'),
                  ('½ lb', '0.5'),
                  ('1 lb', '1'),
                  ('2 lb', '2'),
                ])
                  ActionChip(
                    label: Text(etiqueta),
                    onPressed: () => _usarRapido(valor),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              libras == null
                  ? 'Escribe un peso mayor que cero.'
                  : '${formatearCantidad(libras, permiteFraccion: true, unidadAbreviacion: unidad)}'
                        ' = ${formatoQuetzales((widget.precioPorLibra * libras).round(scale: 2))}',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: libras == null ? colors.textMuted : colors.text,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: libras == null ? null : _confirmar,
          child: const Text('Agregar'),
        ),
      ],
    );
  }
}
