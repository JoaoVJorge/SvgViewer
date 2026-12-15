import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:svg_viewer/controllers/app_controller.dart';
import 'package:svg_viewer/services/svg_rasterizer.dart';
import 'package:svg_viewer/theme.dart';
import 'package:svg_viewer/views/app_view.dart';
import 'package:svg_viewer/views/svg_viewer_view.dart';
import 'package:svg_viewer/widgets/svg_thumb_card.dart';

const _svg = '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="20">'
    '<rect width="40" height="20" fill="blue"/></svg>';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('app_view_test');
    for (final n in ['alpha.svg', 'beta.svg', 'gamma.svg']) {
      File(p.join(root.path, n)).writeAsStringSync(_svg);
    }
  });

  tearDown(() {
    Get.reset();
    root.deleteSync(recursive: true);
  });

  /// Libera watcher/timers do controller antes da verificação de timers
  /// pendentes do flutter_test.
  Future<void> release(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async => Get.reset());
  }

  /// Alterna entre tempo real (I/O, isolates do vector_graphics) e pumps.
  Future<void> settleReal(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
  }

  Future<AppController> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'lastFolder': root.path});
    final prefs = await SharedPreferences.getInstance();
    // Criado fora do FakeAsync: o watcher e o I/O do scan usam timers reais.
    final c = (await tester.runAsync(
      () async => Get.put(AppController(prefs: prefs)),
    ))!;
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        theme: darkTheme,
        home: const AppView(),
      ),
    );
    // A varredura é assíncrona (I/O real): precisa de runAsync.
    await tester.runAsync(() async {
      await c.scan();
      // Pré-aquece as miniaturas (I/O real) para os FutureBuilders resolverem.
      await Future.wait(c.svgFiles.map(thumbnailFor));
    });
    await tester.pump();
    await tester.pump();
    return c;
  }

  testWidgets('mostra os cards, filtra pela busca e mostra a contagem',
      (tester) async {
    final c = await pumpApp(tester);
    expect(find.byType(SvgThumbCard), findsNWidgets(3));
    expect(find.text('|  3 arquivos'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'alp');
    await tester.pump();
    expect(find.byType(SvgThumbCard), findsOneWidget);
    expect(find.text('|  1 de 3'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('Nenhum resultado para a busca.'), findsOneWidget);

    c.searchText.clear();
    await tester.pump();
    expect(find.byType(SvgThumbCard), findsNWidgets(3));
    await release(tester);
  });

  testWidgets('menu de contexto do card com botão direito', (tester) async {
    await pumpApp(tester);
    await tester.tap(
      find.byType(SvgThumbCard).first,
      buttons: kSecondaryButton,
    );
    await tester.pump(const Duration(milliseconds: 400));
    for (final label in [
      'Abrir',
      'Exportar PNG…',
      'Copiar PNG',
      'Copiar caminho',
      'Mostrar no Explorer',
      'Excluir…',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await release(tester);
  });

  testWidgets(
    'Enter no card focado abre o visualizador; setas navegam; Esc fecha',
    (tester) async {
      await pumpApp(tester);

      // Foca o primeiro card (o que o Tab faria) e ativa com Enter.
      final inner = find
          .descendant(
            of: find.byType(SvgThumbCard).first,
            matching: find.byType(GestureDetector),
          )
          .first;
      Focus.of(tester.element(inner)).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SvgViewerView), findsOneWidget);

      // O visualizador lê o arquivo com I/O real.
      await settleReal(tester);

      final title = find.descendant(
        of: find.byType(SvgViewerView),
        matching: find.textContaining('.svg'),
      );
      expect(tester.widget<Text>(title.first).data, 'alpha.svg');
      expect(find.textContaining('40 × 20 px'), findsOneWidget);
      expect(find.text('1/3'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await settleReal(tester);
      expect(tester.widget<Text>(title.first).data, 'beta.svg');
      expect(find.text('2/3'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(SvgViewerView), findsNothing);
      await release(tester);
    },
  );
}
