import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_colors.dart';
import 'package:netra/src/console/netra_gradients.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_level.dart';
import 'package:netra/src/models/netra_type.dart';

/// The icon and colours of each kind of entry and of each status.
enum NetraIcon {
  network(Icons.swap_vert_rounded),
  logs(Icons.notes_rounded),
  storage(Icons.storage_rounded),
  navigation(Icons.alt_route_rounded),
  live(Icons.data_object_rounded),
  success(Icons.check_circle_rounded),
  warning(Icons.warning_rounded),
  error(Icons.error_rounded);

  const NetraIcon(this.data);

  final IconData data;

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
      error =>
        NetraTone(Theme.of(context).colorScheme.error, colors.errorSeat),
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
          child: Icon(icon.data, size: iconSize, color: onGradient),
        ),
      ),
    );
  }
}

/// Every row has a seat, and an `Icon` in a decorated box takes several times
/// as long to build.
class _SeatPainter extends CustomPainter {
  const _SeatPainter(this.icon, this.iconSize, this.tone);

  final IconData icon;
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
    final glyph = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          inherit: false,
          color: tone.icon,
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
