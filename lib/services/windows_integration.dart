import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:path/path.dart' as p;

// ---------------------------------------------------------------------------
// Integracao com o Windows
//
// O app e a DLL de miniaturas (SvgThumbs.dll, em C#) sao instalados juntos:
//   <pasta do exe>\SvgViewer.exe          -> este app (visualizador/ampliar)
//   <pasta do exe>\thumbs\SvgThumbs.dll   -> miniaturas do Explorer
// Este menu permite ligar/desligar as duas integracoes sem o instalador.
// ---------------------------------------------------------------------------

class WindowsIntegration {
  static String get _exePath => Platform.resolvedExecutable;
  static String get _exeDir => p.dirname(_exePath);
  static String get _thumbsDir => p.join(_exeDir, 'thumbs');

  /// Associa .svg a este app no escopo do usuario (HKCU, sem precisar
  /// de administrador).
  static Future<String> associateSvg() async {
    const progId = 'SvgViewer.File';
    final cmds = [
      ['add', r'HKCU\Software\Classes\.svg', '/ve', '/d', progId, '/f'],
      [
        'add', r'HKCU\Software\Classes\' + progId, // ignore: prefer_adjacent_string_concatenation
        '/ve', '/d', 'Arquivo SVG (SvgViewer)', '/f'
      ],
      [
        'add',
        'HKCU\\Software\\Classes\\$progId\\DefaultIcon',
        '/ve',
        '/d',
        '"$_exePath",0',
        '/f'
      ],
      [
        'add',
        'HKCU\\Software\\Classes\\$progId\\shell\\open\\command',
        '/ve',
        '/d',
        '"$_exePath" "%1"',
        '/f'
      ],
    ];
    for (final args in cmds) {
      final r = await Process.run('reg', args);
      if (r.exitCode != 0) return 'Falha: ${r.stderr}';
    }
    _notifyShell();
    return 'Arquivos .svg associados ao SvgViewer.';
  }

  static Future<String> unassociateSvg() async {
    await Process.run(
        'reg', ['delete', r'HKCU\Software\Classes\.svg', '/ve', '/f']);
    await Process.run(
        'reg', ['delete', r'HKCU\Software\Classes\SvgViewer.File', '/f']);
    _notifyShell();
    return 'Associação removida.';
  }

  /// Registra a DLL de miniaturas (precisa de administrador: abre um
  /// PowerShell elevado que roda o script ao lado da DLL).
  static Future<String> installThumbs() =>
      _runElevatedScript('register_thumbs.ps1',
          ok: 'Miniaturas instaladas! O Explorer foi reiniciado.');

  static Future<String> uninstallThumbs() =>
      _runElevatedScript('unregister_thumbs.ps1',
          ok: 'Miniaturas removidas.');

  static Future<String> _runElevatedScript(String script,
      {required String ok}) async {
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
          ffi.Void Function(
              ffi.Int32, ffi.Uint32, ffi.Pointer, ffi.Pointer),
          void Function(int, int, ffi.Pointer, ffi.Pointer)>('SHChangeNotify');
      // SHCNE_ASSOCCHANGED = 0x08000000, SHCNF_IDLIST = 0
      shChangeNotify(0x08000000, 0, ffi.nullptr, ffi.nullptr);
    } catch (_) {
      // melhor esforço
    }
  }
}
