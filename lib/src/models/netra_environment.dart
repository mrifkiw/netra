import 'dart:async';

import 'package:flutter/widgets.dart';

/// A server or setup that the app can use, such as staging.
@immutable
class NetraEnvironment {
  const NetraEnvironment(this.name, {this.details, this.shortName});

  /// Shown in the console. Each environment needs its own.
  final String name;

  /// More about it, such as its address.
  final String? details;

  /// Up to about four letters for the pill around the camera, such as `STG`.
  /// Null: made from [name].
  final String? shortName;

  /// [shortName], or the initials or first letters of [name].
  String get label {
    final short = shortName;
    if (short != null) return short;
    final words = name.trim().split(RegExp(r'\s+'));
    final text = words.length > 1
        ? words.map((word) => word.characters.first).join()
        : words.single.characters.length > 4
            ? '${words.single.characters.take(3)}'
            : words.single;
    return text.toUpperCase();
  }
}

/// Lets the console switch the app to another environment.
///
/// Netra only asks: the app does the switch and remembers it.
class NetraEnvironments {
  const NetraEnvironments({
    required this.all,
    required this.current,
    required this.onChange,
  });

  final List<NetraEnvironment> all;

  /// The name of the one in use now.
  final String Function() current;

  /// Switches the app: save the choice, point the HTTP client to the new
  /// server, sign out if needed. The console waits for it, and shows the error
  /// if it throws.
  final FutureOr<void> Function(NetraEnvironment environment) onChange;

  /// The one in use now. Null when [current] is not in [all].
  NetraEnvironment? get active {
    final name = current();
    for (final environment in all) {
      if (environment.name == name) return environment;
    }
    return null;
  }
}
