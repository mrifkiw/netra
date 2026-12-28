import 'dart:async';

import 'package:flutter/foundation.dart';

/// A server or setup that the app can use, such as staging.
@immutable
class NetraEnvironment {
  const NetraEnvironment(this.name, {this.details});

  /// Shown in the console. Each environment needs its own.
  final String name;

  /// More about it, such as its address.
  final String? details;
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
}
