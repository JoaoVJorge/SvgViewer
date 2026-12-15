import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart' as win;

/// Garante uma unica janela do app: um segundo `SvgViewer.exe "arquivo.svg"`
/// entrega o caminho para a instancia aberta (por um socket local em
/// 127.0.0.1) e encerra. A instancia aberta trata a mensagem como um .svg a
/// abrir, entao so aceita caminhos de arquivos .svg existentes.
class SingleInstance {
  SingleInstance._(this._server);

  static const _port = 47831;

  final ServerSocket _server;
  StreamSubscription<Socket>? _sub;

  /// Tenta virar a instancia principal. Retorna `null` se a porta ja esta
  /// ocupada (outra instancia, ou outro programa).
  static Future<SingleInstance?> tryClaim() async {
    try {
      final server = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        _port,
      );
      return SingleInstance._(server);
    } on SocketException {
      return null;
    }
  }

  /// Entrega [file] (ou so um pedido de foco, se nulo) a instancia aberta.
  /// Retorna `false` se ninguem respondeu: o chamador segue como instancia
  /// normal.
  static Future<bool> forward(String? file) async {
    try {
      // Libera o "roubo" de foco para a janela da instancia principal.
      _allowForeground();
      final socket = await Socket.connect(
        InternetAddress.loopbackIPv4,
        _port,
        timeout: const Duration(seconds: 1),
      );
      socket.write('${file ?? ''}\n');
      await socket.flush();
      await socket.close();
      return true;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    }
  }

  /// Passa a escutar pedidos de outras instancias. [onOpen] recebe o .svg
  /// pedido (ou `null` para so trazer a janela para frente).
  void listen(void Function(String? file) onOpen) {
    _sub = _server.listen((socket) async {
      try {
        final line =
            await utf8.decodeStream(socket).timeout(const Duration(seconds: 2));
        final path = line.trim();
        final ok =
            path.toLowerCase().endsWith('.svg') && File(path).existsSync();
        onOpen(ok ? path : null);
      } catch (_) {
        // Mensagem invalida/incompleta: ignora.
      } finally {
        socket.destroy();
      }
    });
  }

  Future<void> close() async {
    await _sub?.cancel();
    await _server.close();
  }

  /// Traz a janela do app para frente (restaura se minimizada). Procura pela
  /// classe do runner do Flutter + titulo definido em windows/runner/main.cpp.
  static void bringToFront() {
    if (!Platform.isWindows) return;
    final cls = 'FLUTTER_RUNNER_WIN32_WINDOW'.toNativeUtf16();
    final title = 'SvgViewer'.toNativeUtf16();
    try {
      final hwnd = win.FindWindow(cls, title);
      if (hwnd == 0) return;
      if (win.IsIconic(hwnd) != 0) win.ShowWindow(hwnd, win.SW_RESTORE);
      win.SetForegroundWindow(hwnd);
    } catch (_) {
      // melhor esforço
    } finally {
      calloc.free(cls);
      calloc.free(title);
    }
  }

  /// AllowSetForegroundWindow(ASFW_ANY): o processo que acabou de receber o
  /// duplo clique pode permitir que a instancia principal assuma o foco.
  static void _allowForeground() {
    if (!Platform.isWindows) return;
    try {
      win.AllowSetForegroundWindow(0xFFFFFFFF); // ASFW_ANY
    } catch (_) {
      // melhor esforço
    }
  }
}
