import 'package:flutter/material.dart';

/// Devahita's gradients. The values are explained in
/// `docs/design/devahita.md`.
enum NetraGradient {
  samudra(
    [Color(0xFF031933), Color(0xFF062648), Color(0xFF113159), Color(0xFF183D6E)],
    highlight: Color(0xFF7B93B4),
  ),
  samudraBulir(
    [Color(0xFF021935), Color(0xFF01254C), Color(0xFF09305F), Color(0xFF0D3C76)],
    highlight: Color(0xFFEBBE67),
  ),
  sawah(
    [Color(0xFF001007), Color(0xFF003618), Color(0xFF1B643A)],
    highlight: Color(0xFF87A24E),
  ),
  berasSamudra(
    [
      Color(0xFFF3F3F4),
      Color(0xFFDEDFE2),
      Color(0xFFE0E4E9),
      Color(0xFFE9F0FA),
      Color(0xFFCDDAED),
    ],
    highlight: Color(0xFF567298),
    foreground: Color(0xFF13233A),
  );

  const NetraGradient(
    this.colors, {
    required this.highlight,
    this.foreground = const Color(0xFFF7F4EC),
  });

  final List<Color> colors;
  final Color highlight;

  /// For the text and icons on it.
  final Color foreground;

  /// [foreground], or null when the theme has no gradients.
  Color? foregroundOf(BuildContext context) =>
      NetraGradients.of(context) == null ? null : foreground;
}

/// Turns the gradients on. Only the console's own theme has it, so any other
/// theme shows its plain colours.
@immutable
class NetraGradients extends ThemeExtension<NetraGradients> {
  const NetraGradients({required this.empty});

  /// Behind the text of an empty list or pane.
  final NetraGradient empty;

  static NetraGradients? of(BuildContext context) =>
      Theme.of(context).extension<NetraGradients>();

  @override
  NetraGradients copyWith({NetraGradient? empty}) =>
      NetraGradients(empty: empty ?? this.empty);

  @override
  NetraGradients lerp(NetraGradients? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

/// Paints [gradient] behind [child], with a highlight in the top end corner.
/// Without [NetraGradients] in the theme there is only the child.
class NetraGradientBox extends StatelessWidget {
  const NetraGradientBox(
    this.gradient, {
    Key? key,
    this.highlightAlpha = maxHighlightAlpha,
    this.highlightRadius = 0.7,
    this.borderRadius,
    this.padding = EdgeInsets.zero,
    this.child,
  }) : super(key: key);

  /// Text stays readable on a highlight up to this strong.
  static const maxHighlightAlpha = 96;

  final NetraGradient gradient;

  /// How strong the highlight is in the corner, from 0 to 255.
  final int highlightAlpha;

  /// As a part of the shortest side.
  final double highlightRadius;

  final BorderRadius? borderRadius;

  /// Around [child], only when the gradient is painted.
  final EdgeInsetsGeometry padding;

  /// Null: the gradient fills the space it gets.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final child = this.child;
    if (NetraGradients.of(context) == null) {
      return child ?? const SizedBox.shrink();
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: AlignmentDirectional.bottomStart,
          end: AlignmentDirectional.topEnd,
          colors: gradient.colors,
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          gradient: RadialGradient(
            center: AlignmentDirectional.topEnd,
            radius: highlightRadius,
            colors: [
              gradient.highlight.withAlpha(highlightAlpha),
              gradient.highlight.withAlpha(0),
            ],
          ),
        ),
        child: child == null
            ? const SizedBox.expand()
            : Padding(padding: padding, child: child),
      ),
    );
  }
}
