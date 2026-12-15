import 'dart:io';

import 'package:path/path.dart' as p;

/// Um .svg da pasta aberta, com metadados capturados na varredura (evita
/// stat a cada rebuild da grade).
class SvgEntry {
  const SvgEntry({
    required this.file,
    required this.modified,
    required this.size,
    required this.relativePath,
  });

  /// Lê os metadados sem bloquear a thread da UI. [root] é a pasta aberta:
  /// [relativePath] é o caminho do arquivo a partir dela.
  static Future<SvgEntry> load(File file, String root) async {
    final stat = await file.stat();
    return SvgEntry(
      file: file,
      modified: stat.modified,
      size: stat.size,
      relativePath: p.relative(file.path, from: root),
    );
  }

  final File file;
  final DateTime modified;

  /// Tamanho em bytes.
  final int size;

  /// Caminho relativo à pasta aberta (só o nome, se estiver na raiz).
  final String relativePath;

  String get name => p.basename(file.path);

  /// Subpasta (relativa à raiz) onde o arquivo está; vazio na raiz.
  String get subfolder {
    final d = p.dirname(relativePath);
    return d == '.' ? '' : d;
  }

  /// Chave estável para cache/Widget key: muda quando o arquivo muda.
  String get cacheKey => '${file.path}|${modified.millisecondsSinceEpoch}';
}

enum SortMode {
  name('Nome'),
  date('Data de modificação'),
  size('Tamanho');

  const SortMode(this.label);
  final String label;
}

/// Filtra por [query] (trecho do caminho relativo, sem diferenciar
/// maiúsculas) e ordena. Não altera [entries].
List<SvgEntry> filterAndSort(
  List<SvgEntry> entries, {
  String query = '',
  SortMode mode = SortMode.name,
  bool ascending = true,
}) {
  final q = query.trim().toLowerCase();
  final list = q.isEmpty
      ? List<SvgEntry>.of(entries)
      : entries.where((e) => e.relativePath.toLowerCase().contains(q)).toList();

  int byName(SvgEntry a, SvgEntry b) =>
      a.relativePath.toLowerCase().compareTo(b.relativePath.toLowerCase());

  list.sort((a, b) {
    final c = switch (mode) {
      SortMode.name => byName(a, b),
      SortMode.date => a.modified.compareTo(b.modified),
      SortMode.size => a.size.compareTo(b.size),
    };
    // Desempate estável pelo nome.
    final r = c != 0 ? c : byName(a, b);
    return ascending ? r : (c != 0 ? -c : r);
  });
  return list;
}

/// "532 B", "12 KB", "1,2 MB".
String formatBytes(int bytes) {
  String one(double v) => v.toStringAsFixed(1).replaceFirst('.', ',');

  if (bytes < 1024) {
    return '$bytes B';
  }
  final kb = bytes / 1024;
  if (kb < 1024) {
    return kb < 10 ? '${one(kb)} KB' : '${kb.round()} KB';
  }
  return '${one(kb / 1024)} MB';
}
