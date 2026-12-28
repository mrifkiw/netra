import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_colors.dart';
import 'package:netra/src/console/netra_gradients.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_level.dart';
import 'package:netra/src/models/netra_type.dart';

/// The icon and colours of each kind of entry and of each status.
enum NetraIcon {
  network(NetraDuotone.arrows),
  logs(NetraDuotone.text),
  storage(NetraDuotone.database),
  navigation(NetraDuotone.signpost),
  live(NetraDuotone.braces),
  success(NetraDuotone.check),
  warning(NetraDuotone.warning),
  error(NetraDuotone.cross);

  const NetraIcon(this.data);

  final NetraDuotone data;

  Widget widget({required double size, required Color color}) =>
      NetraDuotoneIcon(data, size: size, color: color);

  static NetraIcon ofType(NetraType type) => switch (type) {
        NetraType.network => network,
        NetraType.plain => logs,
        NetraType.database => storage,
        NetraType.navigation => navigation,
      };

  /// A warning or error message shows its status. A failed request stays a
  /// request: its status code tells the rest.
  static NetraIcon of(NetraEntry entry) =>
      entry is PlainNetraEntry && entry.isProblem
          ? entry.level == NetraLevel.warning
              ? warning
              : error
          : ofType(entry.type);

  NetraTone toneOf(BuildContext context) {
    final colors = NetraColors.of(context);
    return switch (this) {
      network => colors.network,
      logs => colors.logs,
      storage => colors.storage,
      navigation => colors.navigation,
      live => colors.live,
      success => NetraTone(colors.success, colors.successSeat),
      warning => NetraTone(colors.warning, colors.warningSeat),
      error => NetraTone(Theme.of(context).colorScheme.error, colors.errorSeat),
    };
  }
}

/// A coloured icon on a round seat. Screen readers skip it, because the words
/// beside it say the same.
class NetraIconSeat extends StatelessWidget {
  const NetraIconSeat(
    this.icon, {
    Key? key,
    this.size = 36,
    this.gradient,
  }) : super(key: key);

  final NetraIcon icon;
  final double size;

  /// Instead of the seat's own colour, where the theme has gradients.
  final NetraGradient? gradient;

  @override
  Widget build(BuildContext context) {
    final gradient = this.gradient;
    final onGradient = gradient?.foregroundOf(context);
    final iconSize = (size * 5 / 9).roundToDouble();
    if (gradient == null || onGradient == null) {
      final tone = icon.toneOf(context);
      return CustomPaint(
        size: Size.square(size),
        painter: _SeatPainter(icon.data, iconSize, tone),
      );
    }
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: NetraGradientBox(
          gradient,
          borderRadius: BorderRadius.circular(size / 2),
          child: Center(
            child: icon.widget(size: iconSize, color: onGradient),
          ),
        ),
      ),
    );
  }
}

/// Every row has a seat, and an `Icon` in a decorated box takes several times
/// as long to build.
class _SeatPainter extends CustomPainter {
  const _SeatPainter(this.icon, this.iconSize, this.tone);

  final NetraDuotone icon;
  final double iconSize;
  final NetraTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.drawCircle(
      center,
      size.shortestSide / 2,
      Paint()..color = tone.seat,
    );
    _paintGlyph(
      canvas,
      center,
      icon.fill,
      tone.icon.withAlpha(NetraDuotone.fillAlpha),
    );
    _paintGlyph(canvas, center, icon.lines, tone.icon);
  }

  void _paintGlyph(Canvas canvas, Offset center, IconData icon, Color color) {
    final glyph = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          inherit: false,
          color: color,
          fontSize: iconSize,
          height: 1,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    glyph
      ..paint(canvas, center - glyph.size.center(Offset.zero))
      ..dispose();
  }

  @override
  bool shouldRepaint(_SeatPainter old) =>
      old.icon != icon ||
      old.iconSize != iconSize ||
      old.tone.icon != tone.icon ||
      old.tone.seat != tone.seat;
}

/// The title of a page about one entry, with its seat.
class NetraSeatTitle extends StatelessWidget {
  const NetraSeatTitle(this.icon, this.text, {Key? key}) : super(key: key);

  final NetraIcon icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NetraIconSeat(icon, size: 44),
          const SizedBox(width: 12),
          Flexible(child: Text(text, overflow: TextOverflow.ellipsis)),
        ],
      );
}
