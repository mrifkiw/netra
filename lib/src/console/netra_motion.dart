import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// How long the console's small movements take. All of them are off when the
/// system asks for less motion.
abstract final class NetraMotion {
  /// Buttons, arrows and content that is switched.
  static const quick = Duration(milliseconds: 150);

  /// Choices, and small things that appear.
  static const select = Duration(milliseconds: 200);

  /// The floating button on its way to the side.
  static const settle = Duration(milliseconds: 250);

  /// A sheet from the bottom.
  static const sheet = Duration(milliseconds: 300);

  /// The marking of new entries.
  static const arrive = Duration(milliseconds: 350);

  static const curve = Cubic(.16, 1, .3, 1);

  /// iOS reports its Reduce Motion setting apart from the one in [MediaQuery].
  static bool isReduced(BuildContext context) =>
      (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
      WidgetsBinding
          .instance.platformDispatcher.accessibilityFeatures.reduceMotion;

  /// [duration], or none with reduced motion.
  static Duration of(BuildContext context, Duration duration) =>
      isReduced(context) ? Duration.zero : duration;

  /// A light vibration for something that worked.
  static void confirm(BuildContext context) {
    if (!isReduced(context)) HapticFeedback.lightImpact();
  }
}
