import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../theme.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/svg_thumb_card.dart';

/// Tela principal: barra flutuante + grade de miniaturas. Aceita arrastar e
/// soltar uma pasta ou .svg na janela; Ctrl+F foca a busca.
class AppView extends GetView<AppController> {
  const AppView({super.key});

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyF, control: true):
            controller.searchFocus.requestFocus,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: _DropZone(
            onDrop: controller.openPath,
            child: SafeArea(
              child: Column(
                children: [
                  const AppTopBar(),
                  Expanded(child: Obx(_buildBody)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (controller.folder.value == null) {
      return _EmptyState(onPick: controller.pickFolder);
    }

    final all = controller.svgFiles;
    final files = controller.visible;
    if (files.isEmpty) {
      if (controller.scanning.value && all.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      return _CenterHint(
        all.isEmpty
            ? 'Nenhum .svg nesta pasta.'
            : 'Nenhum resultado para a busca.',
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 230,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.88,
      ),
      itemCount: files.length,
      itemBuilder: (_, i) => SvgThumbCard(
        key: ValueKey(files[i].cacheKey),
        entry: files[i],
        onTap: () => controller.openViewer(files[i].file),
      ),
    );
  }
}

/// Recebe arquivos/pastas soltos na janela e destaca a área enquanto o
/// usuário arrasta.
class _DropZone extends StatefulWidget {
  const _DropZone({required this.child, required this.onDrop});

  final Widget child;
  final void Function(String path) onDrop;

  @override
  State<_DropZone> createState() => _DropZoneState();
}

class _DropZoneState extends State<_DropZone> {
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DropTarget(
      onDragEntered: (_) => setState(() => _dragging = true),
      onDragExited: (_) => setState(() => _dragging = false),
      onDragDone: (d) {
        setState(() => _dragging = false);
        if (d.files.isNotEmpty) widget.onDrop(d.files.first.path);
      },
      child: Stack(
        children: [
          widget.child,
          if (_dragging)
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: t.topBarBg.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary,
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Solte uma pasta ou arquivo .svg',
                    style: TextStyle(
                      fontFamily: kUiFontFamily,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Escolha ou solte aqui uma pasta com SVGs.',
            style: TextStyle(
              fontFamily: kUiFontFamily,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.folder_open, size: 18),
            label: const Text('Abrir pasta'),
            style: FilledButton.styleFrom(
              backgroundColor: t.buttonBg,
              foregroundColor: t.buttonText,
              side: BorderSide(color: t.buttonBorder),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              textStyle: const TextStyle(
                fontFamily: kUiFontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterHint extends StatelessWidget {
  const _CenterHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        style: TextStyle(
          fontFamily: kUiFontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: context.tokens.textDim,
        ),
      ),
    );
  }
}
