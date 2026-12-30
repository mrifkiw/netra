import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_colors.dart';
import 'package:netra/src/console/netra_gradients.dart';
import 'package:netra/src/console/ui/netra_icons.dart';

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
    final ink = scheme.onSurface;
    final button = _text(17, FontWeight.w600, height: 1.25);
    final field = _text(16, FontWeight.w400, color: ink);
    OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
          borderRadius: NetraRadius.control,
          borderSide: BorderSide(color: color, width: width),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: _family,
      textTheme: TextTheme(
        headlineSmall: _text(28, FontWeight.w600, height: 1.2, color: ink),
        titleLarge: _text(20, FontWeight.w600, height: 1.3, color: ink),
        titleMedium: _text(17, FontWeight.w600, height: 1.35, color: ink),
        titleSmall: _text(17, FontWeight.w600, height: 1.35, color: ink),
        bodyLarge: field,
        bodyMedium: _text(15, FontWeight.w400, color: ink),
        bodySmall: _text(12, FontWeight.w400, height: 1.35, color: ink),
        labelLarge: _text(16, FontWeight.w500, height: 1.25, color: ink),
      ),
      extensions: [
        colors,
        NetraGradients(empty: empty),
        const NetraTexts(casual: casual),
      ],
      scaffoldBackgroundColor: scheme.surface,
      cardColor: card,
      dividerColor: scheme.outlineVariant,
      splashFactory: NoSplash.splashFactory,
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => const Icon(NetraIcons.back),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        // iOS would centre only the titles beside fewer than two buttons.
        centerTitle: false,
        titleTextStyle: _text(20, FontWeight.w600, height: 1.2, color: ink),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: field.copyWith(color: scheme.onSurfaceVariant),
        errorStyle: _text(15, FontWeight.w500, color: scheme.error),
        errorMaxLines: 3,
        border: outline(scheme.outline, 1.5),
        enabledBorder: outline(scheme.outline, 1.5),
        focusedBorder: outline(scheme.primary, 3),
        errorBorder: outline(scheme.error, 1.5),
        focusedErrorBorder: outline(scheme.error, 3),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outline, width: 1.5),
        backgroundColor: scheme.surface,
        selectedColor: scheme.primary,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        labelStyle: _text(16, FontWeight.w500, height: 1.25, color: ink),
        secondaryLabelStyle:
            _text(16, FontWeight.w500, height: 1.25, color: scheme.onPrimary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(shape: shape, textStyle: button),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: shape, textStyle: button),
      ),
      listTileTheme: ListTileThemeData(
        titleTextStyle: _text(17, FontWeight.w500, height: 1.35, color: ink),
        subtitleTextStyle:
            _text(15, FontWeight.w400, color: scheme.onSurfaceVariant),
        iconColor: ink,
        minVerticalPadding: 14,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: shape,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: shape,
        contentTextStyle:
            _text(16, FontWeight.w400, color: scheme.onInverseSurface),
      ),
    );
  }

  static const _family = 'packages/netra/Figtree';

  /// Light, friendly text. Never data or errors.
  static const casual = TextStyle(
    fontFamily: 'packages/netra/Comfortaa',
    fontFamilyFallback: [_family],
    fontSize: 17,
    height: 1.5,
  );

  static TextStyle _text(
    double size,
    FontWeight weight, {
    double height = 1.45,
    Color? color,
  }) =>
      TextStyle(
        fontFamily: _family,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: 0,
        color: color,
      );
}

/// Text styles Material has no name for. Only the console's own theme has
/// them, so any other theme keeps its own fonts.
@immutable
class NetraTexts extends ThemeExtension<NetraTexts> {
  const NetraTexts({required this.casual});

  final TextStyle casual;

  static TextStyle casualOf(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<NetraTexts>()?.casual ?? theme.textTheme.bodyMedium!;
  }

  @override
  NetraTexts copyWith({TextStyle? casual}) =>
      NetraTexts(casual: casual ?? this.casual);

  @override
  NetraTexts lerp(NetraTexts? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
