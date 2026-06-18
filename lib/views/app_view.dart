import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../theme.dart';
import '../widgets/app_top_bar.dart';
import '../widgets/svg_thumb_card.dart';

/// Tela principal: barra flutuante + grade de miniaturas + rodape com a
/// contagem de arquivos. Toda a identidade visual vem do design (Figma).
class AppView extends GetView<AppController> {
  const AppView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppTopBar(),
            Expanded(child: Obx(_buildBody)),
            _buildFooter(context),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (controller.folder.value == null) {
      return _EmptyState(onPick: controller.pickFolder);
    }

    final files = controller.svgFiles;
    if (files.isEmpty) {
      return const _CenterHint('Nenhum .svg nesta pasta.');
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

  Widget _buildFooter(BuildContext context) {
    final t = context.tokens;
    return Obx(() {
      final n = controller.svgFiles.length;
      final hasFolder = controller.folder.value != null;
      final label = hasFolder ? '$n arquivo${n == 1 ? '' : 's'}' : '';
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: kUiFontFamily,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: t.footer,
          ),
        ),
      );
    });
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
          Image.asset(
            'assets/images/logo_without_background.png',
            width: 120,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 18),
          Text(
            'Escolha uma pasta para visualizar os SVGs.',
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
