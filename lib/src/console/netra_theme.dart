import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_colors.dart';
import 'package:netra/src/console/netra_gradients.dart';

/// Corner sizes.
abstract final class NetraRadius {
  static const control = BorderRadius.all(Radius.circular(12));
  static const card = BorderRadius.all(Radius.circular(16));
}

/// The console's own look, Devahita. The values are explained in
/// `docs/design/devahita.md`.
///
/// `ThemeData.cardColor` is the colour of lists, cards and menus, which lie on
/// the `ColorScheme.surface` of the page.
abstract final class NetraTheme {
  static ThemeData of(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  static final light = _theme(
    const ColorScheme.light(
      primary: Color(0xFF0B2E59),
      onPrimary: Color(0xFFF7F4EC),
      primaryContainer: Color(0xFFDFE7F1),
      onPrimaryContainer: Color(0xFF0B2E59),
      secondary: Color(0xFF0B2E59),
      onSecondary: Color(0xFFF7F4EC),
      secondaryContainer: Color(0xFFDFE7F1),
      onSecondaryContainer: Color(0xFF0B2E59),
      tertiary: Color(0xFFE8B23A),
      onTertiary: Color(0xFF13233A),
      error: Color(0xFFB0123C),
      onError: Color(0xFFFFFFFF),
      errorContainer: Color(0xFFFDE4E9),
      onErrorContainer: Color(0xFFB0123C),
      surface: Color(0xFFF7F4EC),
      onSurface: Color(0xFF13233A),
      onSurfaceVariant: Color(0xFF44536A),
      outline: Color(0xFF5A6B82),
      outlineVariant: Color(0xFFE6E0D2),
      inverseSurface: Color(0xFF13233A),
      onInverseSurface: Color(0xFFF7F4EC),
      inversePrimary: Color(0xFFA8CBFF),
      surfaceTint: Colors.transparent,
    ),
    card: const Color(0xFFFFFFFF),
    colors: NetraColors.light,
    empty: NetraGradient.berasSamudra,
  );

  static final dark = _theme(
    const ColorScheme.dark(
      primary: Color(0xFFA8CBFF),
      onPrimary: Color(0xFF0A2347),
      primaryContainer: Color(0xFF2C4D7B),
      onPrimaryContainer: Color(0xFFE1EDFF),
      secondary: Color(0xFFA8CBFF),
      onSecondary: Color(0xFF0A2347),
      secondaryContainer: Color(0xFF2C4D7B),
      onSecondaryContainer: Color(0xFFE1EDFF),
      tertiary: Color(0xFFE8B23A),
      onTertiary: Color(0xFF33230A),
      error: Color(0xFFFFB4C0),
      onError: Color(0xFF52304A),
      errorContainer: Color(0xFF52304A),
      onErrorContainer: Color(0xFFFFB4C0),
      surface: Color(0xFF12263F),
      onSurface: Color(0xFFF3F7FD),
      onSurfaceVariant: Color(0xFFC0CEE1),
      outline: Color(0xFF8FA6C3),
      outlineVariant: Color(0xFF31496B),
      inverseSurface: Color(0xFFF3F7FD),
      onInverseSurface: Color(0xFF13233A),
      inversePrimary: Color(0xFF0B2E59),
      surfaceTint: Colors.transparent,
    ),
    card: const Color(0xFF1B3453),
    colors: NetraColors.dark,
    empty: NetraGradient.samudra,
  );

  // `cardTheme` and `dialogTheme` stay unset: their types differ between
  // Flutter versions.
  static ThemeData _theme(
    ColorScheme scheme, {
    required Color card,
    required NetraColors colors,
    required NetraGradient empty,
  }) {
    const shape = RoundedRectangleBorder(borderRadius: NetraRadius.control);
    // For its text styles, which know the platform's font.
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final label = base.textTheme.labelLarge!;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      cardColor: card,
      dividerColor: scheme.outlineVariant,
      extensions: [colors, NetraGradients(empty: empty)],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: base.textTheme.titleLarge!.copyWith(
          color: scheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
          borderRadius: NetraRadius.control,
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: NetraRadius.control,
          borderSide: BorderSide(color: scheme.outline),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outline),
        backgroundColor: card,
        selectedColor: scheme.primary,
        labelStyle: label.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: label.copyWith(color: scheme.onPrimary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(shape: shape),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: shape),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: shape,
          backgroundColor: card,
          foregroundColor: scheme.onSurface,
          selectedBackgroundColor: scheme.primary,
          selectedForegroundColor: scheme.onPrimary,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: shape,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
      ),
    );
  }
}
