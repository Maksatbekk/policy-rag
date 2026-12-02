import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Color tokens. Widgets read them with `AppColors.of(context)` instead of hardcoding colors.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.text,
    required this.textMuted,
    required this.divider,
    required this.accent,
    required this.danger,
    required this.highlight,
    required this.shadow,
    required this.brand,
    required this.onBrand,
    this.cardBorder = const Color(0x00000000),
  });

  final Color background;
  final Color surface; // cards, input fields
  final Color text;
  final Color textMuted;
  final Color divider;
  final Color accent;
  final Color danger;
  final Color highlight; // specular light on glass (used with low alpha)
  final Color shadow; // drop shadows (used with low alpha)
  final Color brand; // North American University blue: splash background, same in both themes
  final Color onBrand; // text on brand
  final Color cardBorder; // hairline around cards; transparent when cards are tinted fills

  // Warm paper background, white outlined cards, NAU navy accent.
  static const light = AppColors(
    background: Color(0xFFF7F5F0),
    surface: Color(0xFFFFFFFF),
    text: Color(0xFF1A1F2B),
    textMuted: Color(0xFF6B6E76),
    divider: Color(0xFFE6E1D6),
    accent: Color(0xFF002D74),
    danger: Color(0xFFB42318),
    highlight: Color(0xFFFFFFFF),
    shadow: Color(0xFF000000),
    brand: Color(0xFF002D74),
    onBrand: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFE6E1D6),
  );

  static const dark = AppColors(
    background: Color(0xFF0D1220),
    surface: Color(0xFF161C2B),
    text: Color(0xFFEEF0F4),
    textMuted: Color(0xFF9AA2B2),
    divider: Color(0xFF283044),
    accent: Color(0xFFA9C1F0),
    danger: Color(0xFFF97066),
    highlight: Color(0xFFFFFFFF),
    shadow: Color(0xFF000000),
    brand: Color(0xFF002D74),
    onBrand: Color(0xFFFFFFFF),
    cardBorder: Color(0xFF232B3D),
  );

  static AppColors of(BuildContext context) => Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? text,
    Color? textMuted,
    Color? divider,
    Color? accent,
    Color? danger,
    Color? highlight,
    Color? shadow,
    Color? brand,
    Color? onBrand,
    Color? cardBorder,
  }) =>
      AppColors(
        background: background ?? this.background,
        surface: surface ?? this.surface,
        text: text ?? this.text,
        textMuted: textMuted ?? this.textMuted,
        divider: divider ?? this.divider,
        accent: accent ?? this.accent,
        danger: danger ?? this.danger,
        highlight: highlight ?? this.highlight,
        shadow: shadow ?? this.shadow,
        brand: brand ?? this.brand,
        onBrand: onBrand ?? this.onBrand,
        cardBorder: cardBorder ?? this.cardBorder,
      );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
    );
  }
}

/// Type scale. Read with `AppTextStyles.of(context)`; colors default to `text`
/// (or `textMuted` for sectionLabel and caption), override with copyWith(color:).
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles({
    required this.pageTitle,
    required this.stat,
    required this.headline,
    required this.title,
    required this.body,
    required this.bodyStrong,
    required this.callout,
    required this.subhead,
    required this.sectionLabel,
    required this.caption,
    required this.footnote,
    required this.micro,
  });

  final TextStyle pageTitle; // 28 bold: screen titles
  final TextStyle stat; // 24 bold: numbers in stat tiles
  final TextStyle headline; // 20 semibold: profile name
  final TextStyle title; // 17 semibold: questions, card titles, app bar titles
  final TextStyle body; // 16 / 1.5: answer and message text
  final TextStyle bodyStrong; // 16 semibold: row titles that need weight
  final TextStyle callout; // 16 regular, single line: rows, inputs, buttons
  final TextStyle subhead; // 14: previews, source titles
  final TextStyle sectionLabel; // 13 semibold muted, tracked
  final TextStyle caption; // 13 muted
  final TextStyle footnote; // 12 semibold: small pills, stat labels
  final TextStyle micro; // 11 bold: citation numbers, tab labels

  /// Titles, headings and numbers use the serif [display] family; everything else,
  /// answers included, uses the sans [text] family.
  factory AppTextStyles.from(AppColors c) {
    const display = AppFonts.display;
    const text = AppFonts.text;
    const displayWeight = FontWeight.w700;
    const displayTracking = -0.2;
    TextStyle d(double size, {FontWeight? weight, double? height}) => TextStyle(
          fontFamily: display,
          fontSize: size,
          fontWeight: weight ?? displayWeight,
          height: height,
          letterSpacing: displayTracking,
          color: c.text,
        );
    TextStyle t(double size, {FontWeight? weight, double? height, Color? color}) => TextStyle(
          fontFamily: text,
          fontSize: size,
          fontWeight: weight,
          height: height,
          color: color ?? c.text,
        );
    return AppTextStyles(
      pageTitle: d(28),
      stat: d(24),
      headline: d(20, weight: FontWeight.w600),
      title: d(17, weight: FontWeight.w600, height: 1.35),
      body: t(16, height: 1.5),
      bodyStrong: t(16, weight: FontWeight.w600),
      callout: t(16),
      subhead: t(14, height: 1.4),
      sectionLabel: t(13, weight: FontWeight.w600, color: c.textMuted).copyWith(letterSpacing: 0.5),
      caption: t(13, color: c.textMuted),
      footnote: t(12, weight: FontWeight.w600),
      micro: t(11, weight: FontWeight.w700),
    );
  }

  static AppTextStyles of(BuildContext context) => Theme.of(context).extension<AppTextStyles>()!;

  @override
  AppTextStyles copyWith({
    TextStyle? pageTitle,
    TextStyle? stat,
    TextStyle? headline,
    TextStyle? title,
    TextStyle? body,
    TextStyle? bodyStrong,
    TextStyle? callout,
    TextStyle? subhead,
    TextStyle? sectionLabel,
    TextStyle? caption,
    TextStyle? footnote,
    TextStyle? micro,
  }) =>
      AppTextStyles(
        pageTitle: pageTitle ?? this.pageTitle,
        stat: stat ?? this.stat,
        headline: headline ?? this.headline,
        title: title ?? this.title,
        body: body ?? this.body,
        bodyStrong: bodyStrong ?? this.bodyStrong,
        callout: callout ?? this.callout,
        subhead: subhead ?? this.subhead,
        sectionLabel: sectionLabel ?? this.sectionLabel,
        caption: caption ?? this.caption,
        footnote: footnote ?? this.footnote,
        micro: micro ?? this.micro,
      );

  @override
  AppTextStyles lerp(AppTextStyles? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return AppTextStyles(
      pageTitle: l(pageTitle, other.pageTitle),
      stat: l(stat, other.stat),
      headline: l(headline, other.headline),
      title: l(title, other.title),
      body: l(body, other.body),
      bodyStrong: l(bodyStrong, other.bodyStrong),
      callout: l(callout, other.callout),
      subhead: l(subhead, other.subhead),
      sectionLabel: l(sectionLabel, other.sectionLabel),
      caption: l(caption, other.caption),
      footnote: l(footnote, other.footnote),
      micro: l(micro, other.micro),
    );
  }
}

abstract final class AppRadius {
  static const double card = 16;
  static const double small = 12;
  static const double pill = 28; // large enough to make any control up to 56px tall a capsule
  static const double xs = 6; // placeholder bars, tiny chips
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double page = 20;
}

/// Bundled font families (SIL Open Font License, see assets/fonts/*/OFL.txt).
abstract final class AppFonts {
  static const display = 'SourceSerif4'; // titles, headings, numbers
  static const text = 'Inter'; // body, answers, controls
}

abstract final class AppTheme {
  static final light = _build(AppColors.light, Brightness.light);
  static final dark = _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness brightness) {
    // Seed fills the roles we don't set; the surface roles are mapped to tokens so
    // Material widgets (sheets, dialogs, text fields) pick them up.
    final scheme = ColorScheme.fromSeed(seedColor: c.accent, brightness: brightness).copyWith(
      primary: c.accent,
      onPrimary: c.background,
      error: c.danger,
      surface: c.background,
      onSurface: c.text,
      onSurfaceVariant: c.textMuted,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.background,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.surface,
      surfaceContainerHighest: c.divider,
      outlineVariant: c.divider,
      surfaceTint: Colors.transparent,
    );
    final text = AppTextStyles.from(c);

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: AppFonts.text,
    );
    return base.copyWith(
      scaffoldBackgroundColor: c.background,
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.merge(text.pageTitle),
        bodyLarge: base.textTheme.bodyLarge?.merge(text.body),
        bodySmall: base.textTheme.bodySmall?.merge(text.caption),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        // merge (not replace) so the platform font family from the base theme is kept
        titleTextStyle: base.textTheme.titleLarge?.merge(text.title),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
        titleTextStyle: base.textTheme.headlineSmall?.merge(text.title),
        contentTextStyle: base.textTheme.bodyMedium?.merge(text.callout.copyWith(height: 1.4)),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      ),
      dividerTheme: DividerThemeData(color: c.divider, thickness: 0.5, space: 1),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        },
      ),
      extensions: [c, text],
    );
  }
}
