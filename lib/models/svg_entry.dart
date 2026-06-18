import 'dart:io';

/// Um .svg da pasta aberta, com a data de modificação capturada na varredura
/// (evita statSync a cada rebuild da grade).
class SvgEntry {
  SvgEntry(this.file) : modified = file.statSync().modified;

  final File file;
  final DateTime modified;

  /// Chave estável para cache/Widget key: muda quando o arquivo muda.
  String get cacheKey => '${file.path}|${modified.millisecondsSinceEpoch}';
}
