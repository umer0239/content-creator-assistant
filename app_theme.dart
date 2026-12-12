import 'package:flutter/material.dart';
import 'constants.dart';

class Pal {
  const Pal(this.bg, this.card, this.border, this.sheet, this.text, this.muted);
  final Color bg, card, border, sheet, text, muted;
  static const dark = Pal(Color(0xFF090910), Color(0xFF13131F), Color(0xFF26253A),
      Color(0xFF1A192B), Color(0xFFF5F5FA), Color(0xFF9C9BB0));
  static const light = Pal(Color(0xFFF6F5FB), Colors.white, Color(0xFFE2E0F0),
      Colors.white, Color(0xFF15141F), Color(0xFF6B6A80));
}

extension PalX on BuildContext {
  Pal get pal => Theme.of(this).brightness == Brightness.dark ? Pal.dark : Pal.light;
}

ThemeData buildTheme(bool dark) {
  final p = dark ? Pal.dark : Pal.light;
  final base = ThemeData(brightness: dark ? Brightness.dark : Brightness.light, useMaterial3: true);
  TextStyle? h(TextStyle? s) => s?.copyWith(height: 1.5, color: p.text);
  final tt = base.textTheme;
  final text = tt.copyWith(
    headlineLarge: h(tt.headlineLarge),
    headlineMedium: h(tt.headlineMedium),
    headlineSmall: h(tt.headlineSmall),
    titleLarge: h(tt.titleLarge),
    titleMedium: h(tt.titleMedium),
    titleSmall: h(tt.titleSmall),
    bodyLarge: h(tt.bodyLarge),
    bodyMedium: h(tt.bodyMedium),
    bodySmall: h(tt.bodySmall),
    labelLarge: h(tt.labelLarge),
    labelMedium: h(tt.labelMedium),
    labelSmall: h(tt.labelSmall),
  );
  OutlineInputBorder ob(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c));
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: kAccent, brightness: base.brightness).copyWith(
        primary: kAccent, onPrimary: Colors.white, surface: p.card, onSurface: p.text, outline: p.border),
    textTheme: text,
    dividerColor: p.border,
    appBarTheme: AppBarTheme(
        backgroundColor: p.bg, foregroundColor: p.text, elevation: 0, scrolledUnderElevation: 0),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      border: ob(p.border),
      enabledBorder: ob(p.border),
      focusedBorder: ob(kAccent),
      labelStyle: TextStyle(color: p.muted),
      hintStyle: TextStyle(color: p.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
      backgroundColor: kAccent,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
      foregroundColor: p.text,
      side: BorderSide(color: p.border),
      minimumSize: const Size(0, 46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    )),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: kAccent)),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      indicatorColor: kAccent.withAlpha(50),
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11, color: p.text, fontWeight: FontWeight.w600)),
    ),
    snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.sheet,
        contentTextStyle: TextStyle(color: p.text)),
    sliderTheme: const SliderThemeData(activeTrackColor: kAccent, thumbColor: kAccent),
    switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? kAccent : p.border),
        thumbColor: const WidgetStatePropertyAll(Colors.white)),
    checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? kAccent : Colors.transparent),
        side: BorderSide(color: p.muted, width: 1.5)),
  );
}
