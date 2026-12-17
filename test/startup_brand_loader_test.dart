import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:homes/core/startup/startup_brand_loader.dart';
import 'package:homes/core/startup/signature_paths.dart';

void main() {
  Widget app(Future<void> ready, {bool reduced = false, bool dark = false}) =>
      MaterialApp(
          theme: dark ? ThemeData.dark() : ThemeData.light(),
          home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: StartupBrandGate(
                  ready: ready, child: const Text('Homes content'))));

  testWidgets(
      'one opening holds final state for bootstrap, fades and never replays',
      (tester) async {
    final ready = Completer<void>();
    await tester.pumpWidget(app(ready.future));
    await tester.pump(const Duration(milliseconds: 4080));
    expect(find.byType(CustomPaint), findsWidgets);
    expect(
        tester
            .widget<IgnorePointer>(
                find.byKey(const ValueKey('startup-content')))
            .ignoring,
        isTrue);
    ready.complete();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Entering Homes'), findsNothing);
    await tester.pumpWidget(app(ready.future));
    expect(find.bySemanticsLabel('Entering Homes'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'reduced motion completes vectors immediately and uses a short fade',
      (tester) async {
    await tester.pumpWidget(app(Future.value(), reduced: true, dark: true));
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((widget) => widget.painter)
        .whereType<SignaturePainter>()
        .single;
    expect(painter.reduced, isTrue);
    expect(painter.dark, isTrue);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Entering Homes'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disposing during startup stops the controller cleanly',
      (tester) async {
    final ready = Completer<void>();
    await tester.pumpWidget(app(ready.future));
    await tester.pumpWidget(const SizedBox());
    ready.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('supplied Step and outlined lowercase signature are retained', () {
    expect(stepRoofPath, 'M15 43L54 17L105 37');
    expect(homesWordPath, contains('72.504102'));
    expect(homesSignaturePath, contains('172.51685'));
  });

  testWidgets('fast bootstrap still waits for the existing one-shot window',
      (tester) async {
    await tester.pumpWidget(app(Future.value()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 4079));
    expect(find.bySemanticsLabel('Entering Homes'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Entering Homes'), findsNothing);
  });

  testWidgets('bootstrap errors retain the existing completion contract',
      (tester) async {
    final ready = Completer<void>();
    await tester.pumpWidget(app(ready.future));
    ready.completeError(StateError('Local bootstrap failed'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 4080));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Entering Homes'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  for (final size in [const Size(390, 844), const Size(1024, 768)]) {
    for (final dark in [false, true]) {
      testWidgets(
          'approved composition ${size.width} dark=$dark fits and renders',
          (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final key = GlobalKey();
        await tester.pumpWidget(MaterialApp(
            home: RepaintBoundary(
                key: key,
                child: StartupBrandGate(
                    ready: Completer<void>().future, child: const SizedBox())),
            theme: dark ? ThemeData.dark() : ThemeData.light()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 4080));
        expect(tester.takeException(), isNull);
        final output = Platform.environment['HOMES_LOADER_CAPTURE_DIR'];
        if (output != null) {
          await tester.runAsync(() async {
            final image = await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            File('$output/flutter-${size.width.toInt()}-${dark ? 'dark' : 'light'}.png')
                .writeAsBytesSync(data!.buffer.asUint8List());
            image.dispose();
          });
        }
      });
    }
  }
}
