import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Acoes de shell do Windows usadas pelo menu de contexto dos cards.
///
/// Os caminhos vao para o PowerShell por variavel de ambiente (nunca
/// interpolados no comando), entao nomes de arquivo com aspas ou `$` sao
/// seguros.
class ShellActions {
  static const _ps = ['-NoProfile', '-NonInteractive'];

  /// Abre o Explorer com [path] selecionado.
  static Future<void> revealInExplorer(String path) async {
    if (!Platform.isWindows) return;
    await Process.run('explorer.exe', ['/select,$path']);
  }

  /// Copia a imagem PNG para a area de transferencia (formato bitmap).
  static Future<bool> copyPngToClipboard(Uint8List png) async {
    if (!Platform.isWindows) return false;
    final tmp = File(p.join(
      Directory.systemTemp.path,
      'svgviewer_clip_${DateTime.now().microsecondsSinceEpoch}.png',
    ));
    try {
      await tmp.writeAsBytes(png);
      final r = await Process.run(
        'powershell',
        [
          ..._ps,
          '-STA',
          '-Command',
          'Add-Type -AssemblyName System.Windows.Forms,System.Drawing;'
              r'$img=[System.Drawing.Image]::FromFile($env:SV_PATH);'
              r'try{[System.Windows.Forms.Clipboard]::SetImage($img)}'
              r'finally{$img.Dispose()}',
        ],
        environment: {'SV_PATH': tmp.path},
      );
      return r.exitCode == 0;
    } finally {
      try {
        await tmp.delete();
      } catch (_) {}
    }
  }

  /// Manda o arquivo para a Lixeira (recuperavel), sem dialogo.
  static Future<bool> moveToRecycleBin(String path) async {
    if (!Platform.isWindows) return false;
    final r = await Process.run(
      'powershell',
      [
        ..._ps,
        '-Command',
        'Add-Type -AssemblyName Microsoft.VisualBasic;'
            r'[Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile('
            r"$env:SV_PATH,'OnlyErrorDialogs','SendToRecycleBin')",
      ],
      environment: {'SV_PATH': path},
    );
    return r.exitCode == 0;
  }
}
