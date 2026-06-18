import 'package:flutter/rendering.dart';

/// Desenha o fundo xadrez (estilo "transparencia") em um [Canvas].
///
/// Usado tanto pelo [CheckerboardPainter] (preview na tela, com cores do
/// tema) quanto pela rasterizacao do PNG (cores padrao). Por isso as cores
/// sao parametros opcionais: a exportacao continua usando o cinza neutro
/// padrao (e em sincronia com a DLL de miniaturas do Explorer), e a UI
/// passa as cores do design conforme o tema claro/escuro.
void paintCheckerboard(
  Canvas canvas,
  Size size,
  double cell, {
  Color base = const Color(0xFFCFCFCF),
  Color square = const Color(0xFFA9A9A9),
}) {
  final basePaint = Paint()..color = base;
  final squarePaint = Paint()..color = square;
  canvas.drawRect(Offset.zero & size, basePaint);
  for (double y = 0; y < size.height; y += cell) {
    for (double x = 0; x < size.width; x += cell) {
      final odd = (((x / cell).floor() + (y / cell).floor()) % 2) == 1;
      if (odd) {
        canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), squarePaint);
      }
    }
  }
}

class CheckerboardPainter extends CustomPainter {
  const CheckerboardPainter({this.cell = 10, this.base, this.square});

  final double cell;
  final Color? base;
  final Color? square;

  @override
  void paint(Canvas canvas, Size size) => paintCheckerboard(
        canvas,
        size,
        cell,
        base: base ?? const Color(0xFFCFCFCF),
        square: square ?? const Color(0xFFA9A9A9),
      );

  @override
  bool shouldRepaint(covariant CheckerboardPainter old) =>
      old.cell != cell || old.base != base || old.square != square;
}
