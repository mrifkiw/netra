import 'dart:async';

/// A value of the app that the console reads only when someone opens it.
class NetraInspector {
  const NetraInspector(this.name, this.read);

  final String name;
  final FutureOr<Object?> Function() read;
}
