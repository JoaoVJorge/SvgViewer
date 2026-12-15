import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:svg_viewer/controllers/app_controller.dart';
import 'package:svg_viewer/models/svg_entry.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('controller_test');
    for (final n in ['b.svg', 'a.svg', 'logo.svg']) {
      File(p.join(root.path, n)).writeAsStringSync('<svg/>');
    }
  });

  tearDown(() {
    Get.reset();
    root.deleteSync(recursive: true);
  });

  Future<AppController> make(
      [Map<String, Object> prefsValues = const {}]) async {
    SharedPreferences.setMockInitialValues(prefsValues);
    final prefs = await SharedPreferences.getInstance();
    return Get.put(AppController(prefs: prefs));
  }

  test('setFolder varre, filtra e ordena', () async {
    final c = await make();
    c.setFolder(root.path);
    await c.scan();

    expect(c.svgFiles, hasLength(3));
    expect(c.visible.map((e) => e.name), ['a.svg', 'b.svg', 'logo.svg']);

    c.query.value = 'lo';
    expect(c.visible.map((e) => e.name), ['logo.svg']);

    c.query.value = '';
    c.setSortMode(SortMode.name);
    c.toggleAscending();
    expect(c.visible.first.name, 'logo.svg');
  });

  test('tema, ordenação e última pasta são persistidos', () async {
    final c = await make();
    c.toggleTheme();
    c.setSortMode(SortMode.size);
    c.toggleAscending();
    c.setFolder(root.path);

    expect(c.prefs.getBool('isDark'), false);
    expect(c.prefs.getString('sortMode'), 'size');
    expect(c.prefs.getBool('sortAscending'), false);
    expect(c.prefs.getString('lastFolder'), root.path);
  });

  test('restaura preferências e reabre a última pasta', () async {
    final c = await make({
      'isDark': false,
      'sortMode': 'date',
      'sortAscending': false,
      'lastFolder': root.path,
    });
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(c.isDark.value, false);
    expect(c.sortMode.value, SortMode.date);
    expect(c.ascending.value, false);
    expect(c.folder.value, root.path);
  });

  test('última pasta inexistente é ignorada', () async {
    final c = await make({'lastFolder': p.join(root.path, 'gone')});
    expect(c.folder.value, isNull);
  });

  test('pasta apagada esvazia a lista sem erro', () async {
    final c = await make();
    c.setFolder(root.path);
    await c.scan();
    expect(c.svgFiles, isNotEmpty);

    root.deleteSync(recursive: true);
    await c.scan();
    expect(c.svgFiles, isEmpty);
    root.createSync(); // para o tearDown
  });
}
