import 'package:flutter/widgets.dart';

const _family = 'NetraIcons';
const _duotone = 'NetraIconsDuotone';
const _package = 'netra';

/// The Phosphor icons the console uses. To add one, add its code to the font
/// file too: it holds only these.
abstract final class NetraIcons {
  static const arrowUp =
      IconData(0xe08e, fontFamily: _family, fontPackage: _package);
  static const back = IconData(
    0xe058,
    fontFamily: _family,
    fontPackage: _package,
    matchTextDirection: true,
  );
  static const check =
      IconData(0xe182, fontFamily: _family, fontPackage: _package);
  static const next = IconData(
    0xe13a,
    fontFamily: _family,
    fontPackage: _package,
    matchTextDirection: true,
  );
  static const close =
      IconData(0xe4f6, fontFamily: _family, fontPackage: _package);
  static const copy =
      IconData(0xe1ca, fontFamily: _family, fontPackage: _package);
  static const delete =
      IconData(0xe4a6, fontFamily: _family, fontPackage: _package);
  static const servers =
      IconData(0xe2a0, fontFamily: _family, fontPackage: _package);
  static const extension =
      IconData(0xe596, fontFamily: _family, fontPackage: _package);
  static const tools =
      IconData(0xe5d4, fontFamily: _family, fontPackage: _package);
  static const export =
      IconData(0xeaf0, fontFamily: _family, fontPackage: _package);
  static const share =
      IconData(0xe408, fontFamily: _family, fontPackage: _package);
  static const list =
      IconData(0xe2f2, fontFamily: _family, fontPackage: _package);
  static const lock =
      IconData(0xe2fa, fontFamily: _family, fontPackage: _package);
  static const more =
      IconData(0xe208, fontFamily: _family, fontPackage: _package);
  static const radioOn =
      IconData(0xeb08, fontFamily: _family, fontPackage: _package);
  static const radioOff =
      IconData(0xe18a, fontFamily: _family, fontPackage: _package);
  static const refresh =
      IconData(0xe094, fontFamily: _family, fontPackage: _package);
  static const search =
      IconData(0xe30c, fontFamily: _family, fontPackage: _package);
  static const terminal =
      IconData(0xeae8, fontFamily: _family, fontPackage: _package);
  static const show =
      IconData(0xe220, fontFamily: _family, fontPackage: _package);
  static const hide =
      IconData(0xe224, fontFamily: _family, fontPackage: _package);
  static const tree =
      IconData(0xe67c, fontFamily: _family, fontPackage: _package);
  static const text =
      IconData(0xe484, fontFamily: _family, fontPackage: _package);
  static const braces =
      IconData(0xe860, fontFamily: _family, fontPackage: _package);
}

/// An icon of two layers: its lines, and a faint fill behind them.
enum NetraDuotone {
  arrows(
    IconData(0xe099, fontFamily: _duotone, fontPackage: _package),
    IconData(0xe098, fontFamily: _duotone, fontPackage: _package),
  ),
  text(
    IconData(0xe485, fontFamily: _duotone, fontPackage: _package),
    IconData(0xe484, fontFamily: _duotone, fontPackage: _package),
  ),
  database(
    IconData(0xe1df, fontFamily: _duotone, fontPackage: _package),
    IconData(0xe1de, fontFamily: _duotone, fontPackage: _package),
  ),
  signpost(
    IconData(0xe89d, fontFamily: _duotone, fontPackage: _package),
    IconData(0xe89c, fontFamily: _duotone, fontPackage: _package),
  ),
  braces(
    IconData(0xe861, fontFamily: _duotone, fontPackage: _package),
    IconData(0xe860, fontFamily: _duotone, fontPackage: _package),
  ),
  check(
    IconData(0xe185, fontFamily: _duotone, fontPackage: _package),
    IconData(0xe184, fontFamily: _duotone, fontPackage: _package),
  ),
  warning(
    IconData(0xe4e1, fontFamily: _duotone, fontPackage: _package),
    IconData(0xe4e0, fontFamily: _duotone, fontPackage: _package),
  ),
  cross(
    IconData(0xe4f9, fontFamily: _duotone, fontPackage: _package),
    IconData(0xe4f8, fontFamily: _duotone, fontPackage: _package),
  );

  const NetraDuotone(this.lines, this.fill);

  final IconData lines;
  final IconData fill;

  /// How strong the fill is, from 0 to 255.
  static const fillAlpha = 51;
}

/// Shows a [NetraDuotone]. Like an `Icon`, but in two layers.
class NetraDuotoneIcon extends StatelessWidget {
  const NetraDuotoneIcon(
    this.icon, {
    Key? key,
    required this.size,
    required this.color,
  }) : super(key: key);

  final NetraDuotone icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Icon(
            icon.fill,
            size: size,
            color: color.withAlpha(NetraDuotone.fillAlpha),
          ),
          Icon(icon.lines, size: size, color: color),
        ],
      );
}
