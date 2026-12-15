import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../models/svg_entry.dart';
import '../services/svg_rasterizer.dart';
import '../theme.dart';
import 'checkerboard_painter.dart';

/// Card de miniatura no estilo do design (Figma): cantos arredondados,
/// borda/sombra dos tokens, xadrez sensivel ao tema, nome + rotulo de tipo
/// em fonte monoespacada. Leve realce ao passar o mouse (desktop).
///
/// Acessivel: recebe foco por Tab, abre com Enter/Espaco e mostra o menu de
/// contexto com botao direito, tecla de menu ou Shift+F10.
class SvgThumbCard extends StatefulWidget {
  const SvgThumbCard({super.key, required this.entry, required this.onTap});

  final SvgEntry entry;
  final VoidCallback onTap;

  @override
  State<SvgThumbCard> createState() => _SvgThumbCardState();
}

class _OpenMenuIntent extends Intent {
  const _OpenMenuIntent();
}

class _SvgThumbCardState extends State<SvgThumbCard> {
  bool _hover = false;
  bool _focus = false;

  AppController get _c => Get.find<AppController>();

  Future<void> _showMenu(Offset globalPosition) async {
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 0, 0),
      Offset.zero & overlay.size,
    );
    final e = widget.entry;
    final action = await showMenu<VoidCallback>(
      context: context,
      position: position,
      items: [
        PopupMenuItem(value: widget.onTap, child: const Text('Abrir')),
        PopupMenuItem(
          value: () => _c.exportOne(e),
          child: const Text('Exportar PNG…'),
        ),
        PopupMenuItem(
          value: () => _c.copyPng(e),
          child: const Text('Copiar PNG'),
        ),
        PopupMenuItem(
          value: () => _c.copyPath(e),
          child: const Text('Copiar caminho'),
        ),
        PopupMenuItem(
          value: () => _c.revealInExplorer(e),
          child: const Text('Mostrar no Explorer'),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: () => _c.deleteEntry(e),
          child: const Text('Excluir…'),
        ),
      ],
    );
    action?.call();
  }

  void _showMenuAtCenter() {
    final box = context.findRenderObject()! as RenderBox;
    _showMenu(box.localToGlobal(box.size.center(Offset.zero)));
  }

  /// Mensagem curta para o tooltip de erro da miniatura.
  static String _errorText(Object? error) {
    final text = '$error'.replaceFirst(RegExp(r'^\w*Exception:\s*'), '');
    final line = text.split('\n').first;
    return line.length > 160 ? '${line.substring(0, 160)}…' : line;
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final entry = widget.entry;
    final highlighted = _hover || _focus;

    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _focus = v),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.contextMenu): _OpenMenuIntent(),
        SingleActivator(LogicalKeyboardKey.f10, shift: true): _OpenMenuIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap();
            return null;
          },
        ),
        _OpenMenuIntent: CallbackAction<_OpenMenuIntent>(
          onInvoke: (_) {
            _showMenuAtCenter();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        label: '${entry.relativePath}, ${formatBytes(entry.size)}',
        child: GestureDetector(
          onTap: widget.onTap,
          onSecondaryTapDown: (d) => _showMenu(d.globalPosition),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            transform: _hover
                ? Matrix4.translationValues(0, -2, 0)
                : Matrix4.identity(),
            decoration: BoxDecoration(
              color: t.cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _focus
                    ? Theme.of(context).colorScheme.primary
                    : (_hover ? t.buttonBorder : t.cardBorder),
                width: _focus ? 2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: t.cardShadow,
                  blurRadius: highlighted ? 18 : 12,
                  offset: Offset(0, highlighted ? 6 : 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          painter: CheckerboardPainter(
                            cell: 9,
                            base: t.checkB,
                            square: t.checkA,
                          ),
                        ),
                        FutureBuilder<ui.Image>(
                          future: thumbnailFor(entry),
                          builder: (_, snap) {
                            if (snap.hasError) {
                              return Center(
                                child: Tooltip(
                                  message:
                                      'Não foi possível renderizar este SVG:\n'
                                      '${_errorText(snap.error)}',
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: t.textDim,
                                  ),
                                ),
                              );
                            }
                            if (!snap.hasData) {
                              return Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: t.textDim,
                                  ),
                                ),
                              );
                            }
                            return Padding(
                              padding: const EdgeInsets.all(10),
                              child: RawImage(
                                image: snap.data,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: kUiFontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'SVG · ${formatBytes(entry.size)}'
                          '${entry.subfolder.isEmpty ? '' : ' · ${entry.subfolder}'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: kMonoFontFamily,
                            fontSize: 11,
                            letterSpacing: 0.66,
                            color: t.textDim,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
