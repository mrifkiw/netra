import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_type.dart';

/// A tab at the bottom of the console.
///
/// `Netra(tabs: ...)` takes all of them, in order. Mix Netra's own, such as
/// [NetraTab.problems], with yours.
class NetraTab {
  /// A tab with your own content, such as feature flags or a cart.
  ///
  /// It is built when it is first chosen, and then keeps its state until the
  /// console closes.
  const NetraTab({
    required String this.label,
    required IconData this.icon,
    required WidgetBuilder this.builder,
    this.color,
    this.badge,
  })  : kind = null,
        where = null,
        emptyTitle = null,
        emptyBody = null;

  /// A tab with the entries that [where] accepts, such as slow requests. It is
  /// searched and counted like Netra's own.
  const NetraTab.entries({
    required String this.label,
    required IconData this.icon,
    required bool Function(NetraEntry entry) this.where,
    this.color,
    this.emptyTitle,
    this.emptyBody,
  })  : kind = null,
        builder = null,
        badge = null;

  const NetraTab._(NetraTabKind this.kind)
      : label = null,
        icon = null,
        color = null,
        builder = null,
        badge = null,
        where = null,
        emptyTitle = null,
        emptyBody = null;

  static const all = NetraTab._(NetraTabKind.all);
  static const problems = NetraTab._(NetraTabKind.problems);
  static const network = NetraTab._(NetraTabKind.network);
  static const logs = NetraTab._(NetraTabKind.logs);
  static const storage = NetraTab._(NetraTabKind.storage);
  static const navigation = NetraTab._(NetraTabKind.navigation);

  /// The tabs of a console without `tabs`.
  static const defaults = [all, problems, network, logs, storage, navigation];

  /// Which of Netra's own tabs it is. Null: yours. Used by Netra itself.
  final NetraTabKind? kind;

  /// Null for Netra's own, whose names are in `NetraStrings`.
  final String? label;
  final IconData? icon;

  /// The icon's colour while the tab is not chosen. Null: a calm blue.
  final Color? color;

  final WidgetBuilder? builder;

  /// A number shown beside [label]. Zero shows none.
  final ValueListenable<int>? badge;

  /// Called for every entry each time something is logged, so keep it quick.
  final bool Function(NetraEntry entry)? where;

  /// Shown while no entry matches. Null: the texts of an empty console.
  final String? emptyTitle;
  final String? emptyBody;
}

enum NetraTabKind {
  all,
  problems,
  network(NetraType.network),
  logs(NetraType.plain),
  storage(NetraType.database),
  navigation(NetraType.navigation);

  const NetraTabKind([this.type]);

  final NetraType? type;
}
