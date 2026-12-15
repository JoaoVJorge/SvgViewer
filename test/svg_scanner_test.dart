import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:svg_viewer/services/svg_scanner.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('svg_scanner_test');
    File(p.join(root.path, 'a.svg')).writeAsStringSync('<svg/>');
    File(p.join(root.path, 'B.SVG')).writeAsStringSync('<svg/>');
    File(p.join(root.path, 'notes.txt')).writeAsStringSync('x');
    final sub = Directory(p.join(root.path, 'sub'))..createSync();
    File(p.join(sub.path, 'c.svg')).writeAsStringSync('<svg/>');
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('lista só .svg da raiz (extensão sem diferenciar maiúsculas)', () async {
    final entries = await scanSvgs(root.path);
    expect(entries.map((e) => e.name).toSet(), {'a.svg', 'B.SVG'});
  });

  test('recursivo inclui subpastas com caminho relativo', () async {
    final entries = await scanSvgs(root.path, recursive: true);
    expect(entries, hasLength(3));
    final c = entries.firstWhere((e) => e.name == 'c.svg');
    expect(c.relativePath, p.join('sub', 'c.svg'));
    expect(c.subfolder, 'sub');
    expect(c.size, 6);
  });

  test('pasta inexistente lança FileSystemException', () {
    expect(
      scanSvgs(p.join(root.path, 'nope')),
      throwsA(isA<FileSystemException>()),
    );
  });
}
