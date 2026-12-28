import 'package:flutter/material.dart';

/// The status colours Material has no role for. Add your own to the theme's
/// extensions to replace them.
@immutable
class NetraColors extends ThemeExtension<NetraColors> {
  const NetraColors({required this.success, required this.warning});

  static const light = NetraColors(
    success: Color(0xFF1B6B3A),
    warning: Color(0xFF855000),
  );
  static const dark = NetraColors(
    success: Color(0xFF82D9A0),
    warning: Color(0xFFF3BD6C),
  );

  final Color success;
  final Color warning;

  static NetraColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<NetraColors>() ??
        (theme.colorScheme.brightness == Brightness.dark ? dark : light);
  }

  @override
  NetraColors copyWith({Color? success, Color? warning}) => NetraColors(
        success: success ?? this.success,
        warning: warning ?? this.warning,
      );

  @override
  NetraColors lerp(NetraColors? other, double t) => other == null
      ? this
      : NetraColors(
          success: Color.lerp(success, other.success, t)!,
          warning: Color.lerp(warning, other.warning, t)!,
        );
}
