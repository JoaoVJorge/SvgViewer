import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/svg_entry.dart';
import '../widgets/checkerboard_painter.dart';

// ---------------------------------------------------------------------------
// Rasterizacao (preview dentro do app / exportacao para PNG)
// ---------------------------------------------------------------------------

/// Tamanho intrínseco do desenho (viewBox/width/height), ou 512x512 se o SVG
/// não declara um tamanho utilizável.
Future<Size> svgIntrinsicSize(String svgSource) async {
  final info = await vg.loadPicture(SvgStringLoader(svgSource), null);
  try {
    return _usableSize(info.size);
  } finally {
    info.picture.dispose();
  }
}

Size _usableSize(Size size) =>
    size.isEmpty || !size.isFinite ? const Size(512, 512) : size;

/// Rasteriza o SVG com o lado maior igual a [maxSide] pixels (mantendo a
/// proporção).
///
/// Com [squareCanvas] (padrão) o canvas é quadrado e o desenho fica
/// centralizado nele — o que as miniaturas esperam. Sem ele, o canvas tem a
/// proporção real do desenho, sem margem.
Future<ui.Image> rasterizeSvg(
  String svgSource, {
  double maxSide = 1024,
  bool squareCanvas = true,
}) async {
  final pictureInfo = await vg.loadPicture(SvgStringLoader(svgSource), null);
  try {
    final size = _usableSize(pictureInfo.size);
    final side = maxSide.clamp(1, 8192).roundToDouble();
    final scale = side / size.longestSide;

    final w = squareCanvas ? side : (size.width * scale).roundToDouble();
    final h = squareCanvas ? side : (size.height * scale).roundToDouble();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.translate(
      (w - size.width * scale) / 2,
      (h - size.height * scale) / 2,
    );
    canvas.scale(scale);
    canvas.drawPicture(pictureInfo.picture);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
        w.round().clamp(1, 8192), h.round().clamp(1, 8192));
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
  bool squareCanvas = true,
}) async {
  final svgImage = await rasterizeSvg(
    svgSource,
    maxSide: maxSide,
    squareCanvas: squareCanvas,
  );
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
// Cache de miniaturas (LRU): recarregar a pasta nao re-rasteriza arquivos que
// nao mudaram, e as miniaturas usadas por ultimo (as visiveis) sao as ultimas
// a sair. As imagens cacheadas NAO devem ser dispostas por quem as consome.
// ---------------------------------------------------------------------------

const _thumbCacheMax = 256;

// O literal de mapa preserva a ordem de insercao: o primeiro e o menos
// recente.
final _thumbCache = <String, Future<ui.Image>>{};

Future<ui.Image> thumbnailFor(SvgEntry entry, {double maxSide = 256}) {
  final key = entry.cacheKey;

  final hit = _thumbCache.remove(key);
  if (hit != null) {
    _thumbCache[key] = hit; // reinsere: passa a ser o mais recente
    return hit;
  }

  if (_thumbCache.length >= _thumbCacheMax) {
    // Sem dispose: a imagem pode ainda estar na tela; o finalizer do engine
    // libera a memoria quando nada mais a referencia.
    _thumbCache.remove(_thumbCache.keys.first);
  }

  final future = () async {
    final source = await entry.file.readAsString();
    return rasterizeSvg(source, maxSide: maxSide);
  }();
  _thumbCache[key] = future;
  // Falhas nao ficam no cache: um novo build tenta de novo (ex.: o arquivo
  // estava sendo gravado).
  future.then<void>((_) {}, onError: (Object _) {
    _thumbCache.remove(key);
  });
  return future;
}

/// Esvazia o cache (usado em testes).
void clearThumbnailCache() => _thumbCache.clear();
