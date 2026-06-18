import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;

import '../theme.dart';
import '../widgets/checkerboard_painter.dart';

/// Visualizador (ampliar) — destino do duplo clique do Explorer.
/// Reestilizado no idioma do design: cabecalho neutro, xadrez sensivel ao
/// tema e zoom por [InteractiveViewer].
class SvgViewerView extends StatelessWidget {
  const SvgViewerView({super.key, required this.file});

  final File file;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final scheme = Theme.of(context).colorScheme;

    return Dialog(
      insetPadding: const EdgeInsets.all(28),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Cabecalho.
          Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
            decoration: BoxDecoration(
              color: t.topBarBg,
              border: Border(bottom: BorderSide(color: t.topBarBorder)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    p.basename(file.path),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kUiFontFamily,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Fechar',
                  onPressed: Get.back,
                  icon: Icon(Icons.close, color: t.icon),
                ),
              ],
            ),
          ),
          // Conteudo.
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: CheckerboardPainter(
                    cell: 14,
                    base: t.checkB,
                    square: t.checkA,
                  ),
                ),
                InteractiveViewer(
                  maxScale: 32,
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: SvgPicture.file(file, fit: BoxFit.contain),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
