import 'dart:io';

import '../models/svg_entry.dart';

/// Lista os .svg de [dir] (e das subpastas, se [recursive]) sem bloquear a
/// thread da UI. A ordem do resultado não é garantida: use [filterAndSort].
///
/// Lança [FileSystemException] se a pasta não existe ou não pode ser lida.
Future<List<SvgEntry>> scanSvgs(String dir, {bool recursive = false}) async {
  final files = <File>[];
  final stream = Directory(dir).list(recursive: recursive, followLinks: false);
  await for (final e in stream) {
    if (e is File && e.path.toLowerCase().endsWith('.svg')) files.add(e);
  }
  return Future.wait(files.map((f) => SvgEntry.load(f, dir)));
}
