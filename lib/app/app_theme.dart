import 'package:material_ui/material_ui.dart';

const _ink = Color(0xFF3B2A2E);
const _mutedInk = Color(0xFF75605F);
const _rosewood = Color(0xFF8C4A4F);
const _apricot = Color(0xFFF3D3B4);
const _blush = Color(0xFFF8EDE8);
const _petal = Color(0xFFFFFAF7);
const _line = Color(0xFFE3CFC7);

/// Warm, muted colours that leave the attention to the city pictures.
///
/// Widgets use the colour roles below and never the colours themselves, so the
/// look can be changed here alone.
ThemeData buildAppTheme() {
  final colors = ColorScheme.fromSeed(seedColor: _rosewood).copyWith(
    primary: _rosewood,
    onPrimary: Colors.white,
    tertiaryContainer: _apricot,
    onTertiaryContainer: _ink,
    surface: _blush,
    onSurface: _ink,
    onSurfaceVariant: _mutedInk,
    surfaceContainerLow: _petal,
    outlineVariant: _line,
  );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    colorScheme: colors,
    // The menu of suggestions uses the canvas colour.
    canvasColor: Colors.white,
    appBarTheme: AppBarTheme(
      // By default it changes colour as soon as the page scrolls.
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      // The same while scrolling. The shadow is transparent by default.
      elevation: 3,
      scrolledUnderElevation: 3,
      shadowColor: colors.shadow,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      prefixIconColor: colors.primary,
      border: border(colors.outlineVariant),
      enabledBorder: border(colors.outlineVariant),
      focusedBorder: border(colors.primary, 2),
      errorBorder: border(colors.error),
      focusedErrorBorder: border(colors.error, 2),
    ),
  );
}
