import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watcher/watcher.dart';

import '../models/svg_entry.dart';
import '../services/svg_rasterizer.dart';
import '../services/windows_integration.dart';
import '../views/svg_viewer_view.dart';

enum WinAction { associate, unassociate, installThumbs, uninstallThumbs }

/// Controla o estado e as acoes da tela principal (escolha de pasta,
/// varredura de SVGs, exportacao, tema e integracao com o Windows).
class AppController extends GetxController {
  AppController({required this.prefs, this.initialFile});

  static const _kDarkKey = 'isDark';
  static const _kFolderKey = 'lastFolder';

  /// Espera após o último evento do watcher antes de varrer a pasta de novo
  /// (salvar vários arquivos seguidos gera uma rajada de eventos).
  static const _scanDebounce = Duration(milliseconds: 300);

  final SharedPreferences prefs;

  /// Arquivo passado por argumento (duplo clique em um .svg no Explorer).
  final String? initialFile;

  final Rxn<String> folder = Rxn<String>();
  final RxList<SvgEntry> svgFiles = <SvgEntry>[].obs;
  final RxBool exporting = false.obs;
  final RxBool scanning = false.obs;
  late final RxBool isDark = (prefs.getBool(_kDarkKey) ?? true).obs;

  StreamSubscription<WatchEvent>? _watchSub;
  Timer? _debounce;

  /// Incrementa a cada varredura; descarta resultados de varreduras antigas
  /// (ex.: o usuário trocou de pasta no meio de uma varredura).
  int _scanGen = 0;

  /// Titulo reativo da AppBar.
  String get title {
    final dir = folder.value;
    if (dir == null) return 'SvgViewer';
    return 'SvgViewer — ${p.basename(dir)} (${svgFiles.length})';
  }

  void toggleTheme() {
    isDark.toggle();
    prefs.setBool(_kDarkKey, isDark.value);
    Get.changeThemeMode(isDark.value ? ThemeMode.dark : ThemeMode.light);
  }

  @override
  void onInit() {
    super.onInit();
    final f = initialFile;
    if (f != null) {
      setFolder(p.dirname(f));
      return;
    }
    // Sem arquivo de entrada: reabre a última pasta, se ainda existir.
    final last = prefs.getString(_kFolderKey);
    if (last != null && Directory(last).existsSync()) setFolder(last);
  }

  @override
  void onReady() {
    super.onReady();
    // Apos a UI estar pronta, abre direto o visualizador do arquivo recebido.
    final f = initialFile;
    if (f != null) openViewer(File(f));
  }

  @override
  void onClose() {
    _watchSub?.cancel();
    _debounce?.cancel();
    super.onClose();
  }

  Future<void> pickFolder() async {
    final dir = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Escolha a pasta com os SVGs',
    );
    if (dir != null) setFolder(dir);
  }

  void setFolder(String dir) {
    _watchSub?.cancel();
    _debounce?.cancel();
    folder.value = dir;
    svgFiles.clear();
    prefs.setString(_kFolderKey, dir);
    scan();
    _watchSub = DirectoryWatcher(dir).events.listen((event) {
      if (event.path.toLowerCase().endsWith('.svg')) _scheduleScan();
    });
  }

  void _scheduleScan() {
    _debounce?.cancel();
    _debounce = Timer(_scanDebounce, scan);
  }

  /// Varre a pasta sem bloquear a UI. Chamadas concorrentes: vale a última.
  Future<void> scan() async {
    final dir = folder.value;
    if (dir == null) return;
    _debounce?.cancel();
    final gen = ++_scanGen;
    scanning.value = true;
    try {
      final files = <File>[];
      await for (final e in Directory(dir).list()) {
        if (e is File && e.path.toLowerCase().endsWith('.svg')) files.add(e);
      }
      final entries = await Future.wait(files.map(SvgEntry.load));
      if (gen != _scanGen) return;
      entries.sort((a, b) => p
          .basename(a.file.path)
          .toLowerCase()
          .compareTo(p.basename(b.file.path).toLowerCase()));
      svgFiles.assignAll(entries);
    } on FileSystemException {
      // Pasta removida/inacessível, ou arquivo apagado durante a varredura.
      if (gen == _scanGen) svgFiles.clear();
    } finally {
      if (gen == _scanGen) scanning.value = false;
    }
  }

  Future<void> exportAllPng({required bool bakeCheckerboard}) async {
    final dir = folder.value;
    if (dir == null || svgFiles.isEmpty) return;
    exporting.value = true;
    final outDir = Directory(p.join(dir, 'png_export'));
    outDir.createSync(recursive: true);
    var ok = 0, fail = 0;
    for (final entry in svgFiles) {
      try {
        final source = await entry.file.readAsString();
        final image = bakeCheckerboard
            ? await rasterizeSvgWithCheckerboard(source)
            : await rasterizeSvg(source);
        final png = await imageToPng(image);
        image.dispose();
        final name = '${p.basenameWithoutExtension(entry.file.path)}.png';
        await File(p.join(outDir.path, name)).writeAsBytes(png);
        ok++;
      } catch (_) {
        fail++;
      }
    }
    exporting.value = false;
    Get.snackbar(
      'Exportação',
      'Exportados $ok PNG(s) em png_export'
          '${fail > 0 ? ' — $fail falharam' : ''}',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> onWinAction(WinAction action) async {
    final msg = await switch (action) {
      WinAction.associate => WindowsIntegration.associateSvg(),
      WinAction.unassociate => WindowsIntegration.unassociateSvg(),
      WinAction.installThumbs => WindowsIntegration.installThumbs(),
      WinAction.uninstallThumbs => WindowsIntegration.uninstallThumbs(),
    };
    Get.snackbar(
      'Integração com o Windows',
      msg,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void openViewer(File file) {
    Get.dialog(SvgViewerView(file: file));
  }
}
