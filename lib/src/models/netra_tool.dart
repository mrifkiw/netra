import 'package:flutter/widgets.dart';

/// A screen of your own that opens from the console, such as one that
/// switches the server or clears a cache.
class NetraTool {
  const NetraTool({
    required this.label,
    required this.icon,
    required this.builder,
  });

  final String label;
  final IconData icon;

  /// Builds the content. The console adds the page and its title around it.
  final WidgetBuilder builder;
}
