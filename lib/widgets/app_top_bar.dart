import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../theme.dart';

class AppTopBar extends GetView<AppController> {
  const AppTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final n = controller.svgFiles.length;
    final hasFolder = controller.folder.value != null;
    final label = hasFolder ? '$n arquivo${n == 1 ? '' : 's'}' : '';
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: BoxDecoration(
        color: t.topBarBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: t.topBarBorder),
        boxShadow: [
          BoxShadow(
            color: t.topBarShadow,
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          // Marca.
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              'SVG Viewer',
              style: TextStyle(
                fontFamily: kBrandFontFamily,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.18,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),

          hasFolder
              ? Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    '|  $label',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.18,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                )
              : const SizedBox.shrink(),
          const Spacer(),

          // Acoes (reativas).
          Obx(() {
            final hasFolder = controller.folder.value != null;
            final exporting = controller.exporting.value;
            final dark = controller.isDark.value;

            return Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (hasFolder)
                  _GhostButton(
                    tooltip: 'Recarregar',
                    icon: Icons.refresh,
                    onTap: controller.scan,
                  ),
                if (hasFolder)
                  _GhostPopup<bool>(
                    tooltip: 'Exportar PNGs',
                    enabled: !exporting,
                    onSelected: (bake) =>
                        controller.exportAllPng(bakeCheckerboard: bake),
                    items: const [
                      PopupMenuItem(
                        value: false,
                        child: Text('Exportar PNG (fundo transparente)'),
                      ),
                      PopupMenuItem(
                        value: true,
                        child: Text('Exportar PNG (com fundo xadrez)'),
                      ),
                    ],
                    child: exporting
                        ? const _Spinner()
                        : _ghostIcon(Icons.download, t),
                  ),
                _GhostPopup<WinAction>(
                  tooltip: 'Integração com o Windows',
                  onSelected: controller.onWinAction,
                  items: const [
                    PopupMenuItem(
                      value: WinAction.associate,
                      child: Text('Associar .svg a este app (duplo clique)'),
                    ),
                    PopupMenuItem(
                      value: WinAction.installThumbs,
                      child: Text('Instalar miniaturas no Explorer (admin)'),
                    ),
                    PopupMenuDivider(),
                    PopupMenuItem(
                      value: WinAction.unassociate,
                      child: Text('Remover associação .svg'),
                    ),
                    PopupMenuItem(
                      value: WinAction.uninstallThumbs,
                      child: Text('Remover miniaturas do Explorer (admin)'),
                    ),
                  ],
                  child: _ghostIcon(Icons.desktop_windows_outlined, t),
                ),
                _LabeledButton(
                  label: 'Abrir pasta',
                  icon: Icons.folder_open,
                  onTap: controller.pickFolder,
                ),
                _GhostButton(
                  tooltip: dark ? 'Tema claro' : 'Tema escuro',
                  icon: dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  onTap: controller.toggleTheme,
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pecas reutilizaveis no estilo do design.
// ---------------------------------------------------------------------------

Widget _ghostIcon(IconData icon, AppTokens t) =>
    Icon(icon, size: 18, color: t.icon);

/// Botao primario rotulado ("Abrir pasta") — bg solido suave + borda.
class _LabeledButton extends StatelessWidget {
  const _LabeledButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _ButtonShell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: t.buttonText),
            const SizedBox(width: 9),
            Text(
              label,
              style: TextStyle(
                fontFamily: kUiFontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: t.buttonText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botao-icone quadrado ("ghost") 40x40.
class _GhostButton extends StatelessWidget {
  const _GhostButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Tooltip(
      message: tooltip,
      child: _ButtonShell(
        onTap: onTap,
        square: true,
        child: Center(child: _ghostIcon(icon, t)),
      ),
    );
  }
}

/// Variante "ghost" que abre um PopupMenu (exportar / integracao Windows).
class _GhostPopup<T> extends StatelessWidget {
  const _GhostPopup({
    required this.child,
    required this.tooltip,
    required this.items,
    required this.onSelected,
    this.enabled = true,
  });

  final Widget child;
  final String tooltip;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return PopupMenuButton<T>(
      tooltip: tooltip,
      enabled: enabled,
      onSelected: onSelected,
      itemBuilder: (_) => items,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      // O PopupMenuButton ja torna o child tocavel; aqui so a "casca" visual.
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: shellDecoration(t),
        child: child,
      ),
    );
  }
}

/// Decoracao comum (cor + borda + sombra) dos botoes, no raio do design.
BoxDecoration shellDecoration(AppTokens t) => BoxDecoration(
      color: t.buttonBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: t.buttonBorder),
      boxShadow: [
        BoxShadow(
            color: t.buttonShadow, blurRadius: 8, offset: const Offset(0, 2)),
      ],
    );

/// "Casca" tocavel comum dos botoes (borda + sombra + ripple).
class _ButtonShell extends StatelessWidget {
  const _ButtonShell({
    required this.child,
    required this.onTap,
    this.square = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(11);
    return DecoratedBox(
      decoration: shellDecoration(context.tokens),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          hoverColor: Colors.white.withValues(alpha: 0.05),
          child: SizedBox(
            height: 40,
            width: square ? 40 : null,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: context.tokens.icon,
      ),
    );
  }
}
