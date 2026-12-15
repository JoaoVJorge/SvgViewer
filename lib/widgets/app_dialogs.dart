import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/export_options.dart';
import '../theme.dart';

/// Pergunta sim/não. Retorna `false` se o usuário cancelar ou fechar.
Future<bool> confirmDialog({
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final result = await Get.dialog<bool>(
    AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Get.back(result: false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Get.back(result: true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Escolha de tamanho/fundo/proporção antes de exportar PNGs.
class ExportDialog extends StatefulWidget {
  const ExportDialog({super.key, required this.count, required this.initial});

  final int count;
  final ExportOptions initial;

  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  late ExportOptions _o = widget.initial;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final label = widget.count == 1 ? '1 arquivo' : '${widget.count} arquivos';
    return AlertDialog(
      title: Text('Exportar PNG ($label)'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lado maior', style: TextStyle(color: t.textDim)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final s in ExportOptions.sizes)
                  ChoiceChip(
                    label: Text('$s px'),
                    selected: _o.maxSide == s,
                    onSelected: (_) =>
                        setState(() => _o = _o.copyWith(maxSide: s)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Fundo xadrez'),
              subtitle: const Text('Desligado: fundo transparente'),
              value: _o.checkerboard,
              onChanged: (v) =>
                  setState(() => _o = _o.copyWith(checkerboard: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Manter proporção do desenho'),
              subtitle: const Text('Desligado: imagem quadrada com margem'),
              value: _o.keepAspect,
              onChanged: (v) => setState(() => _o = _o.copyWith(keepAspect: v)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: const Text('Cancelar')),
        FilledButton(
          autofocus: true,
          onPressed: () => Get.back(result: _o),
          child: const Text('Exportar'),
        ),
      ],
    );
  }
}
