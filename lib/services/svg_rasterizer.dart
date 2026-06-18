import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/svg_entry.dart';
import '../widgets/checkerboard_painter.dart';

// ---------------------------------------------------------------------------
// Rasterizacao (preview dentro do app / exportacao para PNG)
// ---------------------------------------------------------------------------

/// Rasteriza o SVG em um canvas quadrado de [maxSide] x [maxSide], com o
/// desenho escalado (mantendo proporcao) e centralizado.
Future<ui.Image> rasterizeSvg(String svgSource, {double maxSide = 1024}) async {
  final pictureInfo = await vg.loadPicture(SvgStringLoader(svgSource), null);
  try {
    var size = pictureInfo.size;
    if (size.isEmpty || !size.isFinite) {
      size = const Size(512, 512);
    }
    final side = maxSide.clamp(1, 8192).roundToDouble();
    final scale = side / size.longestSide;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.translate(
      (side - size.width * scale) / 2,
      (side - size.height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.drawPicture(pictureInfo.picture);
    final picture = recorder.endRecording();
    final image = await picture.toImage(side.round(), side.round());
    picture.dispose();
    return image;
  } finally {
    pictureInfo.picture.dispose();
  }
}

Future<ui.Image> rasterizeSvgWithCheckerboard(
  String svgSource, {
  double maxSide = 1024,
  double cellSize = 12,
}) async {
  final svgImage = await rasterizeSvg(svgSource, maxSide: maxSide);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final w = svgImage.width.toDouble();
  final h = svgImage.height.toDouble();

  paintCheckerboard(canvas, Size(w, h), cellSize);
  canvas.drawImage(svgImage, Offset.zero, Paint());

  final picture = recorder.endRecording();
  final result = await picture.toImage(svgImage.width, svgImage.height);
  picture.dispose();
  svgImage.dispose();
  return result;
}

Future<Uint8List> imageToPng(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

// ---------------------------------------------------------------------------
// Cache de miniaturas: recarregar a pasta nao re-rasteriza arquivos que nao
// mudaram. As imagens cacheadas NAO devem ser dispostas por quem as consome.
// ---------------------------------------------------------------------------

const _thumbCacheMax = 256;
final _thumbCache = <String, Future<ui.Image>>{};

Future<ui.Image> thumbnailFor(SvgEntry entry, {double maxSide = 256}) {
  if (_thumbCache.length >= _thumbCacheMax &&
      !_thumbCache.containsKey(entry.cacheKey)) {
    // Evicao FIFO sem dispose: a imagem pode ainda estar na tela; o
    // finalizer do engine libera a memoria quando nada mais a referencia.
    _thumbCache.remove(_thumbCache.keys.first);
  }
  return _thumbCache.putIfAbsent(entry.cacheKey, () async {
    final source = await entry.file.readAsString();
    return rasterizeSvg(source, maxSide: maxSide);
  });
}
