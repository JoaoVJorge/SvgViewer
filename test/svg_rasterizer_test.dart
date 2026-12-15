import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:svg_viewer/models/svg_entry.dart';
import 'package:svg_viewer/services/svg_rasterizer.dart';

const _wide =
    '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="100">'
    '<rect width="200" height="100" fill="red"/></svg>';

void main() {
  testWidgets('tamanho intrínseco', (tester) async {
    await tester.runAsync(() async {
      final size = await svgIntrinsicSize(_wide);
      expect(size.width, 200);
      expect(size.height, 100);
    });
  });

  testWidgets('canvas quadrado centraliza o desenho', (tester) async {
    await tester.runAsync(() async {
      final img = await rasterizeSvg(_wide, maxSide: 100);
      expect((img.width, img.height), (100, 100));
      img.dispose();
    });
  });

  testWidgets('sem canvas quadrado mantém a proporção', (tester) async {
    await tester.runAsync(() async {
      final img = await rasterizeSvg(_wide, maxSide: 100, squareCanvas: false);
      expect((img.width, img.height), (100, 50));
      final png = await imageToPng(img);
      expect(png.sublist(1, 4), [0x50, 0x4E, 0x47]); // "PNG"
      img.dispose();
    });
  });

  testWidgets('fundo xadrez preserva as dimensões', (tester) async {
    await tester.runAsync(() async {
      final img = await rasterizeSvgWithCheckerboard(
        _wide,
        maxSide: 80,
        squareCanvas: false,
      );
      expect((img.width, img.height), (80, 40));
      img.dispose();
    });
  });

  testWidgets('falha na miniatura não fica no cache', (tester) async {
    await tester.runAsync(() async {
      clearThumbnailCache();
      final dir = Directory.systemTemp.createTempSync('svg_thumb_test');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File(p.join(dir.path, 'x.svg'))..writeAsStringSync('nope');
      final entry = await SvgEntry.load(file, dir.path);

      await expectLater(thumbnailFor(entry), throwsA(anything));
      await Future<void>.delayed(Duration.zero); // deixa o cleanup rodar

      // Mesmo cacheKey, mas agora o arquivo é válido: tem que tentar de novo.
      file.writeAsStringSync(_wide);
      final img = await thumbnailFor(entry, maxSide: 32);
      expect(img.width, 32);
    });
  });

  testWidgets('cache devolve o mesmo Future para a mesma chave',
      (tester) async {
    await tester.runAsync(() async {
      clearThumbnailCache();
      final dir = Directory.systemTemp.createTempSync('svg_thumb_test2');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File(p.join(dir.path, 'y.svg'))..writeAsStringSync(_wide);
      final entry = await SvgEntry.load(file, dir.path);

      final a = thumbnailFor(entry);
      final b = thumbnailFor(entry);
      expect(identical(a, b), isTrue);
      expect(await a, isA<ui.Image>());
    });
  });
}
