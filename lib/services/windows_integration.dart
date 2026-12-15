import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:win32_registry/win32_registry.dart';

// ---------------------------------------------------------------------------
// Integracao com o Windows
//
// O app e a DLL de miniaturas (SvgThumbs.dll, em C#) sao instalados juntos:
//   <pasta do exe>\SvgViewer.exe          -> este app (visualizador/ampliar)
//   <pasta do exe>\thumbs\SvgThumbs.dll   -> miniaturas do Explorer
// Este menu permite ligar/desligar as duas integracoes sem o instalador.
// ---------------------------------------------------------------------------

class WindowsIntegration {
  static const _progId = 'SvgViewer.File';
  static const _classes = r'Software\Classes';

  /// Onde guardamos a associacao anterior de .svg, para restaurar ao remover.
  static const _backupKey = r'Software\SvgViewer';
  static const _backupValue = 'PreviousSvgProgId';

  static String get _exePath => Platform.resolvedExecutable;
  static String get _exeDir => p.dirname(_exePath);
  static String get _thumbsDir => p.join(_exeDir, 'thumbs');

  /// Associa .svg a este app no escopo do usuario (HKCU, sem precisar
  /// de administrador). Guarda a associacao anterior para [unassociateSvg].
  static Future<String> associateSvg() async {
    if (!Platform.isWindows) return 'Disponível apenas no Windows.';
    try {
      final previous = _getString('$_classes\\.svg');
      if (previous != null && previous.isNotEmpty && previous != _progId) {
        _setString(_backupKey, _backupValue, previous);
      }
      _setString('$_classes\\.svg', '', _progId);
      _setString('$_classes\\$_progId', '', 'Arquivo SVG (SvgViewer)');
      _setString('$_classes\\$_progId\\DefaultIcon', '', '"$_exePath",0');
      _setString(
        '$_classes\\$_progId\\shell\\open\\command',
        '',
        '"$_exePath" "%1"',
      );
    } catch (e) {
      return 'Falha: $e';
    }
    _notifyShell();
    return 'Arquivos .svg associados ao SvgViewer.';
  }

  /// Remove a associacao e restaura o programa que estava antes (se havia).
  static Future<String> unassociateSvg() async {
    if (!Platform.isWindows) return 'Disponível apenas no Windows.';
    try {
      final previous = _getString(_backupKey, _backupValue);
      final current = _getString('$_classes\\.svg');
      // So mexe em .svg se ainda aponta para o SvgViewer: uma associacao
      // feita depois por outro programa nao e nossa para apagar.
      if (current == _progId) {
        if (previous != null && previous.isNotEmpty) {
          _setString('$_classes\\.svg', '', previous);
        } else {
          _deleteValue('$_classes\\.svg', '');
        }
      }
      _deleteKey('$_classes\\$_progId');
      _deleteKey(_backupKey);
    } catch (e) {
      return 'Falha: $e';
    }
    _notifyShell();
    return 'Associação removida.';
  }

  // Helpers de registro (HKCU). Cada um abre e fecha a propria chave.

  static String? _getString(String path, [String name = '']) {
    RegistryKey? key;
    try {
      key = Registry.openPath(RegistryHive.currentUser, path: path);
      return key.getStringValue(name);
    } catch (_) {
      return null; // chave/valor inexistente
    } finally {
      key?.close();
    }
  }

  static void _setString(String path, String name, String value) {
    final key = Registry.currentUser.createKey(path);
    try {
      key.createValue(RegistryValue.string(name, value));
    } finally {
      key.close();
    }
  }

  static void _deleteValue(String path, String name) {
    final key = Registry.currentUser.createKey(path);
    try {
      key.deleteValue(name);
    } finally {
      key.close();
    }
  }

  static void _deleteKey(String path) {
    try {
      Registry.currentUser.deleteKey(path, recursive: true);
    } catch (_) {
      // Chave inexistente: nada a remover.
    }
  }

  /// Registra a DLL de miniaturas (precisa de administrador: abre um
  /// PowerShell elevado que roda o script ao lado da DLL).
  static Future<String> installThumbs() => _runElevatedScript(
        'register_thumbs.ps1',
        ok: 'Miniaturas instaladas! O Explorer foi reiniciado.',
      );

  static Future<String> uninstallThumbs() => _runElevatedScript(
        'unregister_thumbs.ps1',
        ok: 'Miniaturas removidas.',
      );

  static Future<String> _runElevatedScript(
    String script, {
    required String ok,
  }) async {
    final scriptPath = p.join(_thumbsDir, script);
    if (!File(scriptPath).existsSync()) {
      return 'Script não encontrado: $scriptPath '
          '(a pasta thumbs precisa estar ao lado do exe).';
    }
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      'Start-Process powershell -Verb RunAs -Wait -ArgumentList '
          "'-NoProfile -ExecutionPolicy Bypass -File \"$scriptPath\"'",
    ]);
    if (r.exitCode != 0) {
      return 'Cancelado ou falhou (é preciso aceitar o UAC). ${r.stderr}';
    }
    return ok;
  }

  /// SHChangeNotify(SHCNE_ASSOCCHANGED) — avisa o shell que as
  /// associações mudaram, sem precisar reiniciar o Explorer.
  static void _notifyShell() {
    if (!Platform.isWindows) return;
    try {
      final shell32 = ffi.DynamicLibrary.open('shell32.dll');
      final shChangeNotify = shell32.lookupFunction<
          ffi.Void Function(ffi.Int32, ffi.Uint32, ffi.Pointer, ffi.Pointer),
          void Function(int, int, ffi.Pointer, ffi.Pointer)>('SHChangeNotify');
      // SHCNE_ASSOCCHANGED = 0x08000000, SHCNF_IDLIST = 0
      shChangeNotify(0x08000000, 0, ffi.nullptr, ffi.nullptr);
    } catch (_) {
      // melhor esforço
    }
  }
}
