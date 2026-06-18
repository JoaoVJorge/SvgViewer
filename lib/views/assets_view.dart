import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme.dart';

/// Pagina "Assets": identidade visual do app (logo). Reestilizada no idioma
/// do design.
class AssetsView extends StatelessWidget {
  const AssetsView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Cabecalho flutuante com botao de voltar.
            Container(
              margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                  IconButton(
                    tooltip: 'Voltar',
                    onPressed: Get.back,
                    icon: Icon(Icons.arrow_back, color: t.icon),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Assets',
                    style: TextStyle(
                      fontFamily: kUiFontFamily,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.18,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/logo_without_background.png',
                          width: 220,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'SVG Viewer',
                          style: TextStyle(
                            fontFamily: kUiFontFamily,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Visualizador de SVG para Windows.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: kUiFontFamily,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: t.textDim,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
