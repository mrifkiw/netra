import 'package:flutter/material.dart';

/// An icon's colour and the colour of the round seat behind it.
@immutable
class NetraTone {
  const NetraTone(this.icon, this.seat);

  final Color icon;
  final Color seat;

  static NetraTone lerp(NetraTone a, NetraTone b, double t) => NetraTone(
        Color.lerp(a.icon, b.icon, t)!,
        Color.lerp(a.seat, b.seat, t)!,
      );
}

/// The colours Material has no role for: status, and one for each kind of
/// entry. To replace them, add your own to the extensions of the theme you
/// pass to Netra. Start from [light] or [dark] with [copyWith].
@immutable
class NetraColors extends ThemeExtension<NetraColors> {
  const NetraColors({
    required this.success,
    required this.warning,
    this.successSeat = const Color(0xFFE3F2EA),
    this.warningSeat = const Color(0xFFFFEFD2),
    this.errorSeat = const Color(0xFFFDE4E9),
    this.network = const NetraTone(Color(0xFF1F5FB4), Color(0xFFDCE9FB)),
    this.logs = const NetraTone(Color(0xFF0B2E59), Color(0xFFDFE7F1)),
    this.storage = const NetraTone(Color(0xFF0B6E75), Color(0xFFD8F0F1)),
    this.navigation = const NetraTone(Color(0xFF6A45B8), Color(0xFFEAE3F9)),
    this.live = const NetraTone(Color(0xFF13233A), Color(0xFFE8B23A)),
  });

  static const light = NetraColors(
    success: Color(0xFF1F6B42),
    warning: Color(0xFF854800),
  );
  static const dark = NetraColors(
    success: Color(0xFF84E2B4),
    warning: Color(0xFFFFCD75),
    successSeat: Color(0xFF1C4A43),
    warningSeat: Color(0xFF4A3F2E),
    errorSeat: Color(0xFF52304A),
    network: NetraTone(Color(0xFF9CC3F5), Color(0xFF1F4474)),
    logs: NetraTone(Color(0xFFE1EDFF), Color(0xFF2C4D7B)),
    storage: NetraTone(Color(0xFF7FD6DB), Color(0xFF164A55)),
    navigation: NetraTone(Color(0xFFCDB8FF), Color(0xFF40376F)),
    live: NetraTone(Color(0xFF33230A), Color(0xFFE8B23A)),
  );

  final Color success;
  final Color warning;

  /// Behind the icon of a status. The error icon has the theme's error colour.
  final Color successSeat;
  final Color warningSeat;
  final Color errorSeat;

  final NetraTone network;
  final NetraTone logs;
  final NetraTone storage;
  final NetraTone navigation;
  final NetraTone live;

  static NetraColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<NetraColors>() ??
        (theme.colorScheme.brightness == Brightness.dark ? dark : light);
  }

  @override
  NetraColors copyWith({
    Color? success,
    Color? warning,
    Color? successSeat,
    Color? warningSeat,
    Color? errorSeat,
    NetraTone? network,
    NetraTone? logs,
    NetraTone? storage,
    NetraTone? navigation,
    NetraTone? live,
  }) =>
      NetraColors(
        success: success ?? this.success,
        warning: warning ?? this.warning,
        successSeat: successSeat ?? this.successSeat,
        warningSeat: warningSeat ?? this.warningSeat,
        errorSeat: errorSeat ?? this.errorSeat,
        network: network ?? this.network,
        logs: logs ?? this.logs,
        storage: storage ?? this.storage,
        navigation: navigation ?? this.navigation,
        live: live ?? this.live,
      );

  @override
  NetraColors lerp(NetraColors? other, double t) => other == null
      ? this
      : NetraColors(
          success: Color.lerp(success, other.success, t)!,
          warning: Color.lerp(warning, other.warning, t)!,
          successSeat: Color.lerp(successSeat, other.successSeat, t)!,
          warningSeat: Color.lerp(warningSeat, other.warningSeat, t)!,
          errorSeat: Color.lerp(errorSeat, other.errorSeat, t)!,
          network: NetraTone.lerp(network, other.network, t),
          logs: NetraTone.lerp(logs, other.logs, t),
          storage: NetraTone.lerp(storage, other.storage, t),
          navigation: NetraTone.lerp(navigation, other.navigation, t),
          live: NetraTone.lerp(live, other.live, t),
        );
}
