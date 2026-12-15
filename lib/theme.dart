import 'package:flutter/material.dart';

// =====================================================================
// SVG Suite — identidade visual (Figma) transferida para Flutter.
//
// Substitui app/lib/theme.dart. Os valores aqui sao os MESMOS tokens do
// design (SVG Suite.dc.html): paleta neutra em escala de cinza para a
// "chrome" do app, fontes Nunito (UI) + JetBrains Mono (rotulos de tipo),
// e tons especificos para claro e escuro.
//
// Os tokens que nao cabem no ColorScheme padrao do Material (cores da
// barra flutuante, botoes, sombras, xadrez, rodape) ficam em [AppTokens],
// um ThemeExtension consumido pelos widgets via Theme.of(context).
// =====================================================================

/// Familia monoespacada usada nos rotulos "SVG" dos cards (design: JetBrains
/// Mono). Se a fonte nao estiver empacotada em assets/fonts/, o Flutter cai
/// para a monoespacada do sistema automaticamente.
const String kMonoFontFamily = 'JetBrains Mono';

/// Familia principal da UI (design: Nunito). Cai para a fonte do sistema se
/// nao estiver empacotada.
const String kUiFontFamily = 'Nunito';

/// Fonte decorativa (Bungee Shade, empacotada em assets/fonts/): so para a
/// marca no topo. Usada em textos pequenos ela perde a legibilidade.
const String kBrandFontFamily = 'Bungee';

// ---------------------------------------------------------------------------
// Tokens de design que nao existem no ColorScheme (barra, botoes, sombras...).
// ---------------------------------------------------------------------------
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.pageBg,
    required this.topBarBg,
    required this.topBarBorder,
    required this.topBarHighlight,
    required this.topBarShadow,
    required this.buttonBg,
    required this.buttonBorder,
    required this.buttonText,
    required this.buttonShadow,
    required this.icon,
    required this.cardBg,
    required this.cardBorder,
    required this.cardShadow,
    required this.checkA,
    required this.checkB,
    required this.textDim,
    required this.footer,
  });

  final Color pageBg;
  final Color topBarBg;
  final Color topBarBorder;
  final Color topBarHighlight;
  final Color topBarShadow;
  final Color buttonBg;
  final Color buttonBorder;
  final Color buttonText;
  final Color buttonShadow;
  final Color icon;
  final Color cardBg;
  final Color cardBorder;
  final Color cardShadow;
  final Color checkA;
  final Color checkB;
  final Color textDim;
  final Color footer;

  // Valores extraidos diretamente do design (tema escuro).
  static const dark = AppTokens(
    pageBg: Color(0xFF121212),
    topBarBg: Color(0xFF212121),
    topBarBorder: Color(0xFF2C2C2C),
    topBarHighlight: Color(0x0DFFFFFF), // rgba(255,255,255,.05)
    topBarShadow: Color(0x99000000), // rgba(0,0,0,.6)
    buttonBg: Color(0xFF2A2A2A),
    buttonBorder: Color(0xFF3A3A3A),
    buttonText: Color(0xFFF4F4F4),
    buttonShadow: Color(0x8C000000), // rgba(0,0,0,.55)
    icon: Color(0xFFE8E8E8),
    cardBg: Color(0xFF1A1A1A),
    cardBorder: Color(0xFF282828),
    cardShadow: Color(0x80000000), // rgba(0,0,0,.5)
    checkA: Color(0xFF242424),
    checkB: Color(0xFF181818),
    textDim: Color(0xFF777777),
    footer: Color(0xFF666666),
  );

  // Valores extraidos diretamente do design (tema claro).
  static const light = AppTokens(
    pageBg: Color(0xFFECEEF1),
    topBarBg: Color(0xFFFFFFFF),
    topBarBorder: Color(0xFFE6E8EC),
    topBarHighlight: Color(0xE6FFFFFF), // rgba(255,255,255,.9)
    topBarShadow: Color(0x1A1C2028), // rgba(28,32,40,.10)
    buttonBg: Color(0xFFFFFFFF),
    buttonBorder: Color(0xFFE2E2E6),
    buttonText: Color(0xFF1A1A1A),
    buttonShadow: Color(0x171C2028), // rgba(28,32,40,.09)
    icon: Color(0xFF333333),
    cardBg: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFE8E8EA),
    cardShadow: Color(0x121C2028), // rgba(28,32,40,.07)
    checkA: Color(0xFFECECEC),
    checkB: Color(0xFFF8F8F8),
    textDim: Color(0xFF8A8A8A),
    footer: Color(0xFF8A8A8A),
  );

  @override
  AppTokens copyWith({
    Color? pageBg,
    Color? topBarBg,
    Color? topBarBorder,
    Color? topBarHighlight,
    Color? topBarShadow,
    Color? buttonBg,
    Color? buttonBorder,
    Color? buttonText,
    Color? buttonShadow,
    Color? icon,
    Color? cardBg,
    Color? cardBorder,
    Color? cardShadow,
    Color? checkA,
    Color? checkB,
    Color? textDim,
    Color? footer,
  }) {
    return AppTokens(
      pageBg: pageBg ?? this.pageBg,
      topBarBg: topBarBg ?? this.topBarBg,
      topBarBorder: topBarBorder ?? this.topBarBorder,
      topBarHighlight: topBarHighlight ?? this.topBarHighlight,
      topBarShadow: topBarShadow ?? this.topBarShadow,
      buttonBg: buttonBg ?? this.buttonBg,
      buttonBorder: buttonBorder ?? this.buttonBorder,
      buttonText: buttonText ?? this.buttonText,
      buttonShadow: buttonShadow ?? this.buttonShadow,
      icon: icon ?? this.icon,
      cardBg: cardBg ?? this.cardBg,
      cardBorder: cardBorder ?? this.cardBorder,
      cardShadow: cardShadow ?? this.cardShadow,
      checkA: checkA ?? this.checkA,
      checkB: checkB ?? this.checkB,
      textDim: textDim ?? this.textDim,
      footer: footer ?? this.footer,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    return AppTokens(
      pageBg: Color.lerp(pageBg, other.pageBg, t)!,
      topBarBg: Color.lerp(topBarBg, other.topBarBg, t)!,
      topBarBorder: Color.lerp(topBarBorder, other.topBarBorder, t)!,
      topBarHighlight: Color.lerp(topBarHighlight, other.topBarHighlight, t)!,
      topBarShadow: Color.lerp(topBarShadow, other.topBarShadow, t)!,
      buttonBg: Color.lerp(buttonBg, other.buttonBg, t)!,
      buttonBorder: Color.lerp(buttonBorder, other.buttonBorder, t)!,
      buttonText: Color.lerp(buttonText, other.buttonText, t)!,
      buttonShadow: Color.lerp(buttonShadow, other.buttonShadow, t)!,
      icon: Color.lerp(icon, other.icon, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      checkA: Color.lerp(checkA, other.checkA, t)!,
      checkB: Color.lerp(checkB, other.checkB, t)!,
      textDim: Color.lerp(textDim, other.textDim, t)!,
      footer: Color.lerp(footer, other.footer, t)!,
    );
  }
}

/// Atalho para ler os tokens em qualquer widget: `context.tokens`.
extension AppTokensContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}

// ---------------------------------------------------------------------------
// ThemeData (claro/escuro) construido a partir dos tokens.
// ---------------------------------------------------------------------------
ColorScheme _scheme(Brightness brightness, AppTokens t) {
  final base = ColorScheme.fromSeed(
    seedColor: const Color(0xFF808080),
    brightness: brightness,
  );
  return base.copyWith(
    primary: t.buttonText,
    onPrimary: t.buttonBg,
    surface: t.pageBg,
    onSurface: brightness == Brightness.dark
        ? const Color(0xFFF3F3F3)
        : const Color(0xFF1A1A1A),
    surfaceContainerHighest: t.cardBg,
    outline: t.cardBorder,
    outlineVariant: t.topBarBorder,
    // Sem tonalizacao de elevacao (nada de azul do Material 3).
    surfaceTint: Colors.transparent,
  );
}

ThemeData _build(Brightness brightness) {
  final tokens =
      brightness == Brightness.dark ? AppTokens.dark : AppTokens.light;
  final scheme = _scheme(brightness, tokens);
  final baseText =
      (brightness == Brightness.dark ? ThemeData.dark() : ThemeData.light())
          .textTheme
          .apply(fontFamily: kUiFontFamily);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    extensions: [tokens],
    fontFamily: kUiFontFamily,
    textTheme: baseText,
    scaffoldBackgroundColor: tokens.pageBg,
    canvasColor: tokens.pageBg,
    cardColor: tokens.cardBg,

    // O app usa uma barra flutuante propria (AppTopBar), mas mantemos o
    // AppBarTheme neutro para qualquer AppBar nativo remanescente.
    appBarTheme: AppBarTheme(
      backgroundColor: tokens.topBarBg,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),

    popupMenuTheme: PopupMenuThemeData(
      color: tokens.topBarBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: tokens.topBarBorder),
      ),
    ),

    // Flutter 3.27+ normalizou os component themes: dialogTheme agora e
    // DialogThemeData. Este projeto usa Flutter >= 3.38.
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.topBarBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.topBarBorder),
      ),
    ),

    snackBarTheme: SnackBarThemeData(
      backgroundColor: tokens.topBarBg,
      contentTextStyle:
          TextStyle(color: scheme.onSurface, fontFamily: kUiFontFamily),
      actionTextColor: scheme.onSurface,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: tokens.topBarBorder),
      ),
    ),
  );
}

final lightTheme = _build(Brightness.light);
final darkTheme = _build(Brightness.dark);
