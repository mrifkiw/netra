import 'package:flutter/widgets.dart';

extension NetraRouteXs on Route? {
  String get routeName => this?.settings.name ?? 'unknown';
}
