import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:netra/src/console/netra_motion.dart';

/// Devahita's gradients. The values are explained in
/// `docs/design/devahita.md`.
enum NetraGradient {
  samudra(
    [
      Color(0xFF031933),
      Color(0xFF062648),
      Color(0xFF113159),
      Color(0xFF183D6E)
    ],
    highlight: Color(0xFF7B93B4),
  ),
  samudraBulir(
    [
      Color(0xFF021935),
      Color(0xFF01254C),
      Color(0xFF09305F),
      Color(0xFF0D3C76)
    ],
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
    this.isMoving = false,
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

  /// Whether the colours drift for a while after it appears. With reduced
  /// motion it stays still.
  final bool isMoving;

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
    final content = child == null
        ? const SizedBox.expand()
        : Padding(padding: padding, child: child);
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
        child: isMoving
            ? _NetraDrift(gradient, borderRadius: borderRadius, child: content)
            : content,
      ),
    );
  }
}

/// The colours a moving [gradient] blends, as OKLab: its own, and the highlight
/// as strong as text stays readable on.
@visibleForTesting
List<Color> netraDriftColors(NetraGradient gradient) => [
      ...gradient.colors,
      Color.alphaBlend(
        gradient.highlight.withAlpha(NetraGradientBox.maxHighlightAlpha),
        gradient.colors.last,
      ),
    ];

/// Paints the moving gradient over the still one. If the shader cannot be
/// used, the still one stays.
class _NetraDrift extends StatefulWidget {
  const _NetraDrift(this.gradient, {this.borderRadius, required this.child});

  final NetraGradient gradient;
  final BorderRadius? borderRadius;
  final Widget child;

  static Future<ui.FragmentProgram>? _program;

  @override
  State<_NetraDrift> createState() => _NetraDriftState();
}

class _NetraDriftState extends State<_NetraDrift>
    with SingleTickerProviderStateMixin {
  /// It slows down and rests after this, so an open page costs nothing.
  static const _length = Duration(seconds: 14);

  /// The blur hides the difference with a smoother one.
  static const _framesPerSecond = 30;

  late final Ticker _ticker;
  final _frame = ValueNotifier<int>(0);
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    // Not made on first use, as that can be in `dispose`, which is too late.
    _ticker = createTicker(_tick);
    _load();
  }

  Future<void> _load() async {
    try {
      final program = await (_NetraDrift._program ??=
          ui.FragmentProgram.fromAsset(
              'packages/netra/shaders/netra_gradient.frag'));
      if (!mounted) return;
      setState(() => _shader = program.fragmentShader());
      _start();
    } catch (_) {
      // A gradient must never stop a page.
    }
  }

  void _start() {
    final isDone = _frame.value >= _length.inSeconds * _framesPerSecond;
    if (_shader == null || isDone || _ticker.isActive) return;
    if (!NetraMotion.isReduced(context)) _ticker.start();
  }

  void _tick(Duration elapsed) {
    _frame.value = min(elapsed, _length).inMilliseconds *
        _framesPerSecond ~/
        Duration.millisecondsPerSecond;
    if (elapsed >= _length) _ticker.stop();
  }

  static Duration min(Duration a, Duration b) => a < b ? a : b;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (NetraMotion.isReduced(context)) {
      _ticker.stop();
    } else {
      _start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shader?.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    if (shader == null || NetraMotion.isReduced(context)) return widget.child;
    return CustomPaint(
      painter: _DriftPainter(
        shader,
        _frame,
        gradient: widget.gradient,
        borderRadius: widget.borderRadius,
      ),
      child: widget.child,
    );
  }
}

class _DriftPainter extends CustomPainter {
  _DriftPainter(
    this.shader,
    this.frame, {
    required this.gradient,
    required this.borderRadius,
  }) : super(repaint: frame);

  final ui.FragmentShader shader;
  final ValueNotifier<int> frame;
  final NetraGradient gradient;
  final BorderRadius? borderRadius;

  static const _stops = 6;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final seconds = frame.value / _NetraDriftState._framesPerSecond;
    final part = seconds / _NetraDriftState._length.inSeconds;
    // One pixel per logical pixel: it is a blur, and a full pass costs up to
    // nine times as much.
    final width = size.width.ceil();
    final height = size.height.ceil();
    final small = Offset.zero & Size(width.toDouble(), height.toDouble());

    var index = 0;
    void set(double value) => shader.setFloat(index++, value);
    set(small.width);
    set(small.height);
    // Starts at once and comes to rest slowly.
    set(gradient.index * 9 + 40 * Curves.easeOutSine.transform(part));
    set(1.4 + gradient.index * 2.3);
    final colors = netraDriftColors(gradient);
    for (var i = 0; i < _stops; i++) {
      final at = i * (colors.length - 1) / (_stops - 1);
      final from = at.floor();
      final to = at.ceil();
      _oklab(Color.lerp(colors[from], colors[to], at - from)!).forEach(set);
    }

    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(small, Paint()..shader = shader);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    canvas.save();
    if (borderRadius != null) {
      canvas.clipRRect(borderRadius!.toRRect(Offset.zero & size));
    }
    canvas
      ..drawImageRect(
        image,
        small,
        Offset.zero & size,
        Paint()
          ..filterQuality = FilterQuality.low
          // Fades in over the still gradient.
          ..color = Color.fromRGBO(0, 0, 0, (seconds / .6).clamp(0, 1)),
      )
      ..restore();
    image.dispose();
    picture.dispose();
  }

  static List<double> _oklab(Color color) {
    double linear(int shift) {
      // ignore: deprecated_member_use
      final x = ((color.value >> shift) & 0xFF) / 255;
      return x <= .04045 ? x / 12.92 : pow((x + .055) / 1.055, 2.4).toDouble();
    }

    double root(double x) => pow(x, 1 / 3).toDouble();
    final r = linear(16), g = linear(8), b = linear(0);
    final l = root(.4122214708 * r + .5363325363 * g + .0514459929 * b);
    final m = root(.2119034982 * r + .6806995451 * g + .1073969566 * b);
    final s = root(.0883024619 * r + .2817188376 * g + .6299787005 * b);
    return [
      .2104542553 * l + .793617785 * m - .0040720468 * s,
      1.9779984951 * l - 2.428592205 * m + .4505937099 * s,
      .0259040371 * l + .7827717662 * m - .808675766 * s,
    ];
  }

  @override
  bool shouldRepaint(_DriftPainter old) =>
      old.shader != shader ||
      old.gradient != gradient ||
      old.borderRadius != borderRadius;
}
