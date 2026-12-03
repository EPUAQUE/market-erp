import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_pos/shared/widgets/visor_imagen.dart';

// PNG de 1x1 px transparente.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

void main() {
  testWidgets('abre la foto con zoom, alterna con doble toque y se cierra', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                mostrarImagenAmpliada(context, bytes: _png, titulo: 'Galletas'),
            child: const Text('abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('Galletas'), findsOneWidget);

    final visor = tester.widget<InteractiveViewer>(
      find.byType(InteractiveViewer),
    );
    expect(visor.maxScale, 5);
    final controlador = visor.transformationController!;

    final centro = tester.getCenter(find.byType(InteractiveViewer));
    await tester.tapAt(centro);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(centro);
    await tester.pumpAndSettle();
    expect(controlador.value.getMaxScaleOnAxis(), closeTo(2.5, 0.01));

    await tester.tapAt(centro);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(centro);
    await tester.pumpAndSettle();
    expect(controlador.value.getMaxScaleOnAxis(), closeTo(1, 0.01));

    await tester.tap(find.byTooltip('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('galería: carga las demás fotos y se desliza entre ellas', (
    tester,
  ) async {
    final completa = Completer<List<FotoVisor>>();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => mostrarGaleria(
              context,
              fotos: [FotoVisor.bytes(_png)],
              cargarGaleria: completa.future,
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    // Una sola foto: sin contador.
    expect(find.text('1 / 3'), findsNothing);

    completa.complete([
      FotoVisor.bytes(_png),
      FotoVisor.bytes(_png),
      FotoVisor.bytes(_png),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
  });
}
