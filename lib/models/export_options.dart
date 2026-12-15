/// Opções de exportação de PNG.
class ExportOptions {
  const ExportOptions({
    this.maxSide = 1024,
    this.checkerboard = false,
    this.keepAspect = true,
  });

  /// Lado maior da imagem, em pixels.
  final int maxSide;

  /// Fundo xadrez no PNG (senão, fundo transparente).
  final bool checkerboard;

  /// Proporção real do desenho, sem margem (senão, canvas quadrado).
  final bool keepAspect;

  static const sizes = [256, 512, 1024, 2048, 4096];

  ExportOptions copyWith({int? maxSide, bool? checkerboard, bool? keepAspect}) {
    return ExportOptions(
      maxSide: maxSide ?? this.maxSide,
      checkerboard: checkerboard ?? this.checkerboard,
      keepAspect: keepAspect ?? this.keepAspect,
    );
  }
}
