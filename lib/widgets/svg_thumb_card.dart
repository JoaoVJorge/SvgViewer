import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../models/svg_entry.dart';
import '../services/svg_rasterizer.dart';
import '../theme.dart';
import 'checkerboard_painter.dart';

/// Card de miniatura no estilo do design (Figma): cantos arredondados,
/// borda/sombra dos tokens, xadrez sensivel ao tema, nome + rotulo de tipo
/// em fonte monoespacada. Leve realce ao passar o mouse (desktop).
class SvgThumbCard extends StatefulWidget {
  const SvgThumbCard({super.key, required this.entry, required this.onTap});

  final SvgEntry entry;
  final VoidCallback onTap;

  @override
  State<SvgThumbCard> createState() => _SvgThumbCardState();
}

class _SvgThumbCardState extends State<SvgThumbCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final type =
        p.extension(widget.entry.file.path).replaceFirst('.', '').toUpperCase();

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          transform: _hover
              ? (Matrix4.identity()..translate(0.0, -2.0))
              : Matrix4.identity(),
          decoration: BoxDecoration(
            color: t.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hover ? t.buttonBorder : t.cardBorder,
            ),
            boxShadow: [
              BoxShadow(
                color: t.cardShadow,
                blurRadius: _hover ? 18 : 12,
                offset: Offset(0, _hover ? 6 : 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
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
                        future: thumbnailFor(widget.entry),
                        builder: (_, snap) {
                          if (snap.hasError) {
                            return Center(
                              child: Icon(Icons.broken_image_outlined,
                                  color: t.textDim),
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
                        p.basename(widget.entry.file.path),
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
                        type,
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
    );
  }
}
