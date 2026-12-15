import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:vector_math/vector_math_64.dart' show Matrix4, Vector3;
import 'package:watcher/watcher.dart';

import '../controllers/app_controller.dart';
import '../models/svg_entry.dart';
import '../services/svg_rasterizer.dart';
import '../theme.dart';
import '../widgets/checkerboard_painter.dart';

enum _Backdrop { checker, white, black }

/// Visualizador (ampliar) — destino do duplo clique do Explorer.
///
/// Setas navegam entre os arquivos da grade, Esc fecha, `0` ajusta à tela e
/// `1` mostra em 100%. Recarrega sozinho quando o arquivo muda no disco.
class SvgViewerView extends StatefulWidget {
  const SvgViewerView({super.key, required this.file});

  final File file;

  @override
  State<SvgViewerView> createState() => _SvgViewerViewState();
}

class _SvgViewerViewState extends State<SvgViewerView> {
  static const _padding = 28.0;

  final _transform = TransformationController();
  AppController get _c => Get.find<AppController>();

  late File _file = widget.file;
  String? _source;
  Size? _size;
  int _bytes = 0;
  String? _error;
  _Backdrop _backdrop = _Backdrop.checker;
  Size _viewport = Size.zero;

  StreamSubscription<WatchEvent>? _watchSub;
  Timer? _reloadTimer;
  int _loadGen = 0;

  @override
  void initState() {
    super.initState();
    _open(_file);
  }

  @override
  void dispose() {
    _watchSub?.cancel();
    _reloadTimer?.cancel();
    _transform.dispose();
    super.dispose();
  }

  void _open(File file) {
    _file = file;
    _transform.value = Matrix4.identity();
    _watchSub?.cancel();
    _watchSub = FileWatcher(file.path).events.listen((_) {
      _reloadTimer?.cancel();
      _reloadTimer = Timer(const Duration(milliseconds: 150), _load);
    });
    _load();
  }

  Future<void> _load() async {
    final gen = ++_loadGen;
    try {
      final source = await _file.readAsString();
      final size = await svgIntrinsicSize(source);
      final bytes = await _file.length();
      if (!mounted || gen != _loadGen) return;
      setState(() {
        _source = source;
        _size = size;
        _bytes = bytes;
        _error = null;
      });
    } catch (e) {
      if (!mounted || gen != _loadGen) return;
      setState(() {
        _source = null;
        _size = null;
        _error = '$e'.replaceFirst(RegExp(r'^\w*Exception:\s*'), '');
      });
    }
  }

  // -- Navegacao entre arquivos ---------------------------------------------

  List<SvgEntry> get _siblings => _c.visible;

  int get _index => _siblings.indexWhere((e) => e.file.path == _file.path);

  void _step(int delta) {
    final list = _siblings;
    final i = _index;
    if (i < 0 || list.length < 2) return;
    final next = (i + delta) % list.length;
    setState(() => _open(list[next < 0 ? next + list.length : next].file));
  }

  // -- Zoom -----------------------------------------------------------------

  /// Escala em que o desenho cabe na área visível (zoom "ajustado").
  double get _fitScale {
    final size = _size;
    if (size == null || _viewport.isEmpty) return 1;
    final w = _viewport.width - 2 * _padding;
    final h = _viewport.height - 2 * _padding;
    if (w <= 0 || h <= 0) return 1;
    return math.min(w / size.width, h / size.height);
  }

  void _fit() => _transform.value = Matrix4.identity();

  /// 100%: um pixel do SVG por pixel lógico da tela, centrado.
  void _actualSize() {
    final k = 1 / _fitScale;
    final c = Offset(_viewport.width / 2, _viewport.height / 2);
    _transform.value = Matrix4.identity()
      ..translateByVector3(Vector3(c.dx, c.dy, 0))
      ..scaleByVector3(Vector3(k, k, 1))
      ..translateByVector3(Vector3(-c.dx, -c.dy, 0));
  }

  String get _zoomLabel {
    final pct = _fitScale * _transform.value.getMaxScaleOnAxis() * 100;
    return '${pct.round()}%';
  }

  Future<SvgEntry> _entry() => SvgEntry.load(_file, p.dirname(_file.path));

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final scheme = Theme.of(context).colorScheme;
    final list = _siblings;
    final index = _index;
    final hasNav = index >= 0 && list.length > 1;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): Get.back,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _step(1),
        const SingleActivator(LogicalKeyboardKey.digit0): _fit,
        const SingleActivator(LogicalKeyboardKey.digit1): _actualSize,
      },
      child: Focus(
        autofocus: true,
        child: Dialog(
          insetPadding: const EdgeInsets.all(28),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // Cabecalho.
              Container(
                padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
                decoration: BoxDecoration(
                  color: t.topBarBg,
                  border: Border(bottom: BorderSide(color: t.topBarBorder)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.basename(_file.path),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: kUiFontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          if (_size != null)
                            ListenableBuilder(
                              listenable: _transform,
                              builder: (_, __) => Text(
                                '${_size!.width.round()} × ${_size!.height.round()} px'
                                ' · ${formatBytes(_bytes)} · $_zoomLabel',
                                style: TextStyle(
                                  fontFamily: kMonoFontFamily,
                                  fontSize: 11,
                                  color: t.textDim,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (hasNav) ...[
                      _action(
                          Icons.chevron_left, 'Anterior (←)', () => _step(-1)),
                      Text(
                        '${index + 1}/${list.length}',
                        style: TextStyle(
                          fontFamily: kMonoFontFamily,
                          fontSize: 12,
                          color: t.textDim,
                        ),
                      ),
                      _action(
                          Icons.chevron_right, 'Próximo (→)', () => _step(1)),
                      const SizedBox(width: 8),
                    ],
                    _action(
                        Icons.fit_screen_outlined, 'Ajustar à tela (0)', _fit),
                    _action(Icons.looks_one_outlined, 'Tamanho real 100% (1)',
                        _actualSize),
                    _action(
                      switch (_backdrop) {
                        _Backdrop.checker => Icons.grid_on,
                        _Backdrop.white => Icons.light_mode_outlined,
                        _Backdrop.black => Icons.dark_mode_outlined,
                      },
                      'Alternar fundo',
                      () => setState(() => _backdrop = _Backdrop.values[
                          (_backdrop.index + 1) % _Backdrop.values.length]),
                    ),
                    _action(Icons.copy_outlined, 'Copiar PNG',
                        () async => _c.copyPng(await _entry())),
                    _action(Icons.folder_open_outlined, 'Mostrar no Explorer',
                        () async => _c.revealInExplorer(await _entry())),
                    _action(Icons.close, 'Fechar (Esc)', Get.back),
                  ],
                ),
              ),
              // Conteudo.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    _viewport = constraints.biggest;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildBackdrop(t),
                        _buildContent(t),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(IconData icon, String tooltip, VoidCallback onPressed) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20, color: context.tokens.icon),
    );
  }

  Widget _buildBackdrop(AppTokens t) {
    return switch (_backdrop) {
      _Backdrop.checker => CustomPaint(
          painter:
              CheckerboardPainter(cell: 14, base: t.checkB, square: t.checkA),
        ),
      _Backdrop.white => const ColoredBox(color: Colors.white),
      _Backdrop.black => const ColoredBox(color: Colors.black),
    };
  }

  Widget _buildContent(AppTokens t) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.broken_image_outlined, size: 40, color: t.textDim),
              const SizedBox(height: 12),
              Text(
                'Não foi possível abrir este SVG.\n$_error',
                textAlign: TextAlign.center,
                style: TextStyle(color: t.textDim),
              ),
            ],
          ),
        ),
      );
    }
    final source = _source;
    if (source == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return InteractiveViewer(
      transformationController: _transform,
      maxScale: 64,
      child: Padding(
        padding: const EdgeInsets.all(_padding),
        child: SvgPicture(
          SvgStringLoader(source),
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.contain,
          errorBuilder: (_, error, __) => Center(
            child: Text('$error', style: TextStyle(color: t.textDim)),
          ),
        ),
      ),
    );
  }
}
