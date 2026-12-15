import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:watcher/watcher.dart';

import '../models/export_options.dart';
import '../models/svg_entry.dart';
import '../services/shell_actions.dart';
import '../services/single_instance.dart';
import '../services/svg_rasterizer.dart';
import '../services/svg_scanner.dart';
import '../services/windows_integration.dart';
import '../views/svg_viewer_view.dart';
import '../widgets/app_dialogs.dart';

enum WinAction { associate, unassociate, installThumbs, uninstallThumbs }

/// Controla o estado e as acoes da tela principal (escolha de pasta,
/// varredura de SVGs, busca/ordenacao, exportacao, tema e integracao com o
/// Windows).
class AppController extends GetxController {
  AppController({required this.prefs, this.initialFile});

  static const _kDarkKey = 'isDark';
  static const _kFolderKey = 'lastFolder';
  static const _kSortKey = 'sortMode';
  static const _kAscKey = 'sortAscending';
  static const _kRecursiveKey = 'recursive';

  /// Espera após o último evento do watcher antes de varrer a pasta de novo
  /// (salvar vários arquivos seguidos gera uma rajada de eventos).
  static const _scanDebounce = Duration(milliseconds: 300);

  final SharedPreferences prefs;

  /// Arquivo passado por argumento (duplo clique em um .svg no Explorer).
  final String? initialFile;

  final Rxn<String> folder = Rxn<String>();

  /// Todos os .svg da pasta (sem filtro). Para a grade, use [visible].
  final RxList<SvgEntry> svgFiles = <SvgEntry>[].obs;
  final RxBool scanning = false.obs;

  late final RxBool isDark = (prefs.getBool(_kDarkKey) ?? true).obs;
  late final RxBool recursive = (prefs.getBool(_kRecursiveKey) ?? false).obs;
  late final Rx<SortMode> sortMode = _loadSortMode().obs;
  late final RxBool ascending = (prefs.getBool(_kAscKey) ?? true).obs;
  final RxString query = ''.obs;

  /// Campo de busca da barra (limpo ao trocar de pasta; Ctrl+F foca).
  final TextEditingController searchText = TextEditingController();
  final FocusNode searchFocus = FocusNode();

  // Exportação em lote.
  final RxBool exporting = false.obs;
  final RxInt exportDone = 0.obs;
  final RxInt exportTotal = 0.obs;
  bool _cancelExport = false;
  ExportOptions _lastExport = const ExportOptions();

  StreamSubscription<WatchEvent>? _watchSub;
  Timer? _debounce;

  /// Incrementa a cada varredura; descarta resultados de varreduras antigas
  /// (ex.: o usuário trocou de pasta no meio de uma varredura).
  int _scanGen = 0;

  SortMode _loadSortMode() {
    final name = prefs.getString(_kSortKey);
    return SortMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => SortMode.name,
    );
  }

  /// Arquivos a mostrar: [svgFiles] com a busca e a ordem aplicadas.
  List<SvgEntry> get visible => filterAndSort(
        svgFiles,
        query: query.value,
        mode: sortMode.value,
        ascending: ascending.value,
      );

  void toggleTheme() {
    isDark.toggle();
    prefs.setBool(_kDarkKey, isDark.value);
    Get.changeThemeMode(isDark.value ? ThemeMode.dark : ThemeMode.light);
  }

  void setSortMode(SortMode mode) {
    sortMode.value = mode;
    prefs.setString(_kSortKey, mode.name);
  }

  void toggleAscending() {
    ascending.toggle();
    prefs.setBool(_kAscKey, ascending.value);
  }

  void toggleRecursive() {
    recursive.toggle();
    prefs.setBool(_kRecursiveKey, recursive.value);
    scan();
  }

  @override
  void onInit() {
    super.onInit();
    searchText.addListener(() => query.value = searchText.text);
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
    searchText.dispose();
    searchFocus.dispose();
    super.onClose();
  }

  /// Chamado quando outra instância do app pede para abrir [file] (ou só
  /// para trazer a janela para frente, se nulo).
  void onExternalOpen(String? file) {
    if (file != null) {
      final dir = p.dirname(file);
      if (folder.value == null || !p.equals(folder.value!, dir)) {
        setFolder(dir);
      }
      openViewer(File(file));
    }
    SingleInstance.bringToFront();
  }

  Future<void> pickFolder() async {
    final dir = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Escolha a pasta com os SVGs',
    );
    if (dir != null) setFolder(dir);
  }

  /// Abre [path]: uma pasta vira a pasta atual; um .svg abre no visualizador
  /// (e sua pasta vira a atual). Usado por arrastar e soltar.
  void openPath(String path) {
    if (FileSystemEntity.isDirectorySync(path)) {
      setFolder(path);
    } else if (path.toLowerCase().endsWith('.svg') && File(path).existsSync()) {
      onExternalOpen(path);
    }
  }

  void setFolder(String dir) {
    _watchSub?.cancel();
    _debounce?.cancel();
    folder.value = dir;
    searchText.clear();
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
      final entries = await scanSvgs(dir, recursive: recursive.value);
      if (gen != _scanGen) return;
      svgFiles.assignAll(entries);
    } on FileSystemException {
      // Pasta removida/inacessível, ou arquivo apagado durante a varredura.
      if (gen == _scanGen) svgFiles.clear();
    } finally {
      if (gen == _scanGen) scanning.value = false;
    }
  }

  // -------------------------------------------------------------------------
  // Exportacao
  // -------------------------------------------------------------------------

  Future<Uint8List> _renderPng(SvgEntry entry, ExportOptions o) async {
    final source = await entry.file.readAsString();
    final side = o.maxSide.toDouble();
    final image = o.checkerboard
        ? await rasterizeSvgWithCheckerboard(
            source,
            maxSide: side,
            squareCanvas: !o.keepAspect,
          )
        : await rasterizeSvg(source,
            maxSide: side, squareCanvas: !o.keepAspect);
    try {
      return await imageToPng(image);
    } finally {
      image.dispose();
    }
  }

  /// Exporta os arquivos visíveis para `<pasta>/png_export`, mantendo a
  /// estrutura de subpastas.
  Future<void> exportAllPng() async {
    final dir = folder.value;
    final entries = visible;
    if (dir == null || entries.isEmpty || exporting.value) return;

    final opts = await Get.dialog<ExportOptions>(
      ExportDialog(count: entries.length, initial: _lastExport),
    );
    if (opts == null) return;
    _lastExport = opts;

    final outDir = p.join(dir, 'png_export');
    String targetOf(SvgEntry e) =>
        p.join(outDir, p.setExtension(e.relativePath, '.png'));

    final existing = entries.where((e) => File(targetOf(e)).existsSync());
    if (existing.isNotEmpty) {
      final ok = await confirmDialog(
        title: 'Sobrescrever PNGs?',
        message: '${existing.length} arquivo(s) em png_export já existem '
            'e serão substituídos.',
        confirmLabel: 'Sobrescrever',
      );
      if (!ok) return;
    }

    _cancelExport = false;
    exporting.value = true;
    exportDone.value = 0;
    exportTotal.value = entries.length;
    var ok = 0, fail = 0;
    try {
      for (final entry in entries) {
        if (_cancelExport) break;
        try {
          final png = await _renderPng(entry, opts);
          final out = File(targetOf(entry));
          await out.parent.create(recursive: true);
          await out.writeAsBytes(png);
          ok++;
        } catch (_) {
          fail++;
        }
        exportDone.value++;
      }
    } finally {
      exporting.value = false;
    }
    final cancelled = _cancelExport;
    Get.snackbar(
      cancelled ? 'Exportação cancelada' : 'Exportação',
      'Exportados $ok PNG(s) em png_export'
      '${fail > 0 ? ' — $fail falharam' : ''}',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void cancelExport() => _cancelExport = true;

  /// Exporta um único arquivo, em um local escolhido pelo usuário.
  Future<void> exportOne(SvgEntry entry) async {
    final opts = await Get.dialog<ExportOptions>(
      ExportDialog(count: 1, initial: _lastExport),
    );
    if (opts == null) return;
    _lastExport = opts;

    var path = await FilePicker.platform.saveFile(
      dialogTitle: 'Salvar PNG',
      fileName: p.setExtension(entry.name, '.png'),
      type: FileType.custom,
      allowedExtensions: const ['png'],
    );
    if (path == null) return;
    if (!path.toLowerCase().endsWith('.png')) path = '$path.png';
    try {
      await File(path).writeAsBytes(await _renderPng(entry, opts));
      _toast('Exportação', 'PNG salvo em ${p.basename(path)}');
    } catch (e) {
      _toast('Exportação', 'Falha ao exportar: $e');
    }
  }

  // -------------------------------------------------------------------------
  // Acoes do menu de contexto
  // -------------------------------------------------------------------------

  Future<void> copyPng(SvgEntry entry) async {
    try {
      final png = await _renderPng(entry, const ExportOptions());
      final ok = await ShellActions.copyPngToClipboard(png);
      _toast('Copiar PNG', ok ? 'Imagem copiada.' : 'Não foi possível copiar.');
    } catch (e) {
      _toast('Copiar PNG', 'Falha: $e');
    }
  }

  Future<void> copyPath(SvgEntry entry) async {
    await Clipboard.setData(ClipboardData(text: entry.file.path));
    _toast('Copiar caminho', 'Caminho copiado.');
  }

  Future<void> revealInExplorer(SvgEntry entry) =>
      ShellActions.revealInExplorer(entry.file.path);

  Future<void> deleteEntry(SvgEntry entry) async {
    final ok = await confirmDialog(
      title: 'Excluir arquivo?',
      message: '${entry.relativePath} será movido para a Lixeira.',
      confirmLabel: 'Excluir',
    );
    if (!ok) return;
    final done = await ShellActions.moveToRecycleBin(entry.file.path);
    if (!done) _toast('Excluir', 'Não foi possível excluir o arquivo.');
    await scan();
  }

  Future<void> onWinAction(WinAction action) async {
    final msg = await switch (action) {
      WinAction.associate => WindowsIntegration.associateSvg(),
      WinAction.unassociate => WindowsIntegration.unassociateSvg(),
      WinAction.installThumbs => WindowsIntegration.installThumbs(),
      WinAction.uninstallThumbs => WindowsIntegration.uninstallThumbs(),
    };
    _toast('Integração com o Windows', msg);
  }

  void openViewer(File file) {
    Get.dialog(SvgViewerView(file: file));
  }

  void _toast(String title, String message) {
    Get.snackbar(title, message, snackPosition: SnackPosition.BOTTOM);
  }
}
