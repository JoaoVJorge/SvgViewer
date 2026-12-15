import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:svg_viewer/models/svg_entry.dart';

SvgEntry entry(
  String rel, {
  int size = 100,
  DateTime? modified,
}) =>
    SvgEntry(
      file: File('/root/$rel'),
      modified: modified ?? DateTime(2024),
      size: size,
      relativePath: rel,
    );

void main() {
  group('SvgEntry', () {
    test('name e subfolder', () {
      expect(entry('a.svg').name, 'a.svg');
      expect(entry('a.svg').subfolder, '');
      expect(entry('icons/ui/a.svg').subfolder,
          'icons/ui'.replaceAll('/', Platform.pathSeparator));
    });

    test('cacheKey muda quando a data de modificação muda', () {
      final a = entry('a.svg', modified: DateTime(2024, 1, 1));
      final b = entry('a.svg', modified: DateTime(2024, 1, 2));
      expect(a.cacheKey, isNot(b.cacheKey));
    });
  });

  group('filterAndSort', () {
    final items = [
      entry('b.svg', size: 30, modified: DateTime(2024, 1, 2)),
      entry('A.svg', size: 10, modified: DateTime(2024, 1, 3)),
      entry('c.svg', size: 20, modified: DateTime(2024, 1, 1)),
    ];

    List<String> names(List<SvgEntry> l) => l.map((e) => e.name).toList();

    test('por nome ignora maiúsculas', () {
      expect(names(filterAndSort(items)), ['A.svg', 'b.svg', 'c.svg']);
    });

    test('por tamanho e por data', () {
      expect(
        names(filterAndSort(items, mode: SortMode.size)),
        ['A.svg', 'c.svg', 'b.svg'],
      );
      expect(
        names(filterAndSort(items, mode: SortMode.date)),
        ['c.svg', 'b.svg', 'A.svg'],
      );
    });

    test('ordem decrescente', () {
      expect(
        names(filterAndSort(items, mode: SortMode.size, ascending: false)),
        ['b.svg', 'c.svg', 'A.svg'],
      );
    });

    test('empate desempata por nome, também no decrescente', () {
      final tied = [entry('b.svg'), entry('a.svg')];
      expect(
        names(filterAndSort(tied, mode: SortMode.size, ascending: false)),
        ['a.svg', 'b.svg'],
      );
    });

    test('filtra por trecho do caminho, sem diferenciar maiúsculas', () {
      expect(names(filterAndSort(items, query: ' B.S ')), ['b.svg']);
      expect(filterAndSort(items, query: 'zzz'), isEmpty);
    });

    test('não altera a lista original', () {
      final copy = List<SvgEntry>.of(items);
      filterAndSort(items, mode: SortMode.size);
      expect(items, copy);
    });
  });

  group('formatBytes', () {
    test('unidades', () {
      expect(formatBytes(532), '532 B');
      expect(formatBytes(1536), '1,5 KB');
      expect(formatBytes(20 * 1024), '20 KB');
      expect(formatBytes((1.2 * 1024 * 1024).round()), '1,2 MB');
    });
  });
}
