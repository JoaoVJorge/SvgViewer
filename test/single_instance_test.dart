import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:svg_viewer/services/single_instance.dart';

/// Espera (até 2 s) a lista ter [n] itens.
Future<void> _waitFor(List<Object?> list, int n) async {
  final deadline = DateTime.now().add(const Duration(seconds: 2));
  while (list.length < n && DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(list.length, n);
}

void main() {
  test('segunda instância entrega o .svg à primeira', () async {
    final dir = Directory.systemTemp.createTempSync('single_instance_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final svg = File(p.join(dir.path, 'a.svg'))..writeAsStringSync('<svg/>');

    final primary = await SingleInstance.tryClaim();
    expect(primary, isNotNull);
    addTearDown(() => primary!.close());

    // Porta ocupada: a segunda tentativa não vira instância principal.
    expect(await SingleInstance.tryClaim(), isNull);

    final received = <String?>[];
    primary!.listen(received.add);

    expect(await SingleInstance.forward(svg.path), isTrue);
    await _waitFor(received, 1);
    expect(received[0], svg.path);

    // Só foco, sem arquivo.
    expect(await SingleInstance.forward(null), isTrue);
    await _waitFor(received, 2);
    expect(received[1], isNull);
  });

  test('ignora caminhos que não são .svg existentes', () async {
    final primary = await SingleInstance.tryClaim();
    addTearDown(() => primary!.close());
    final received = <String?>[];
    primary!.listen(received.add);

    expect(await SingleInstance.forward('/etc/passwd'), isTrue);
    await _waitFor(received, 1);
    expect(await SingleInstance.forward('/nao/existe.svg'), isTrue);
    await _waitFor(received, 2);
    expect(received, [null, null]);
  });

  test('sem instância aberta, forward retorna false', () async {
    expect(await SingleInstance.forward(null), isFalse);
  });
}
