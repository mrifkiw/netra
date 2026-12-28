import 'package:flutter/material.dart';
import 'package:netra/netra.dart';

/// A widget that detects taps and shows the [Netra] widget when the user
class NetraMagicalTap extends StatefulWidget {
  /// The widget below this widget in the tree.
  final Widget child;

  /// How this gesture detector should behave during hit testing.
  ///
  /// Defaults to [HitTestBehavior.translucent].
  final HitTestBehavior behavior;

  /// The [Netra] instance to show when the user taps the widget.
  final Netra netra;

  /// Creates a new instance of [NetraMagicalTap].
  ///
  /// The [child] and [netra] arguments are required.
  const NetraMagicalTap({
    Key? key,
    required this.child,
    required this.netra,
    this.behavior = HitTestBehavior.translucent,
  }) : super(key: key);

  @override
  State<NetraMagicalTap> createState() => _NetraMagicalTapState();
}

class _NetraMagicalTapState extends State<NetraMagicalTap> {
  late int _count;

  @override
  void initState() {
    super.initState();

    _count = 0;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: widget.behavior,
      onTap: () {
        _count++;

        if (_count == 10) {
          _count = 0;
          widget.netra.button.show(context);
        }
      },
      child: widget.child,
    );
  }
}
