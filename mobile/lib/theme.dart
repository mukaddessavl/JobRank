import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Yarışma alanı: maç, vitrin ve başlıkların koyu zemini. Açık ve koyu temada aynıdır.
const pine = Color(0xFF0A2E26);
const pineRaised = Color(0xFF17483C);
const pineEdge = Color(0xFF051B16);

/// Ana eylem ve doğru cevap.
const mint = Color(0xFF3DDC97);
const mintEdge = Color(0xFF1D9C66);

/// Yalnızca birincilik ve seçilen cevap.
const gold = Color(0xFFFFC23D);
const goldEdge = Color(0xFFC98A0B);

/// Süre baskısı ve yanlış cevap.
const coral = Color(0xFFFF7A66);

const onPine = Color(0xFFF2FBF6);
const onPineMuted = Color(0xFFA9CDBF);

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0B7A57), brightness: brightness)
      .copyWith(
        surface: dark ? const Color(0xFF071C17) : const Color(0xFFEFF4F0),
        surfaceContainerLowest: dark ? const Color(0xFF0F2A23) : Colors.white,
        surfaceContainerHigh: dark ? const Color(0xFF173A31) : const Color(0xFFDFE9E3),
        surfaceContainerHighest: dark ? const Color(0xFF1E463B) : const Color(0xFFD5E1DA),
        primary: dark ? mint : const Color(0xFF0B7A57),
      );
  final base = ThemeData(colorScheme: scheme);
  final text = base.textTheme;
  OutlineInputBorder border(Color color, [double width = 1.5]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: color, width: width),
  );

  return base.copyWith(
    textTheme: text.copyWith(
      displayLarge: text.displayLarge?.merge(scoreStyle),
      displayMedium: text.displayMedium?.merge(scoreStyle),
      displaySmall: text.displaySmall?.merge(scoreStyle),
      headlineLarge: text.headlineLarge?.merge(scoreStyle),
      headlineMedium: text.headlineMedium?.merge(scoreStyle),
      headlineSmall: text.headlineSmall?.merge(scoreStyle),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: pine,
      foregroundColor: onPine,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      titleTextStyle: TextStyle(
        fontFamily: 'Skor',
        fontSize: 26,
        fontWeight: FontWeight.w700,
        color: onPine,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: mint,
        foregroundColor: pine,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: mint,
      foregroundColor: pine,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      indicatorColor: dark ? pineRaised : pine,
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? gold : scheme.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? scheme.onSurface : scheme.onSurfaceVariant,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: border(scheme.outlineVariant),
      enabledBorder: border(scheme.outlineVariant),
      focusedBorder: border(scheme.primary, 2.5),
      errorBorder: border(scheme.error),
      focusedErrorBorder: border(scheme.error, 2.5),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: text.headlineSmall?.merge(scoreStyle).copyWith(color: scheme.onSurface),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
  );
}

/// Skor tabelası yazısı: başlıklar ve sayılar.
const scoreStyle = TextStyle(
  fontFamily: 'Skor',
  fontWeight: FontWeight.w700,
  letterSpacing: -0.3,
  height: 1.1,
);

/// Puan ve sıra gibi değişen sayılar genişlik değiştirmesin diye.
const tabular = [FontFeature.tabularFigures()];
