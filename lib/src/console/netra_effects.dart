import 'dart:math';

import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/netra.dart';

/// Makes [child] a little smaller while it is touched.
class NetraPress extends StatefulWidget {
  const NetraPress({Key? key, this.scale = .985, required this.child})
      : super(key: key);

  final double scale;
  final Widget child;

  @override
  State<NetraPress> createState() => _NetraPressState();
}

class _NetraPressState extends State<NetraPress> {
  bool _isDown = false;

  void _set(bool isDown) => setState(() => _isDown = isDown);

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
          scale: _isDown && !NetraMotion.isReduced(context) ? widget.scale : 1,
          duration: NetraMotion.of(context, NetraMotion.quick),
          curve: NetraMotion.curve,
          child: widget.child,
        ),
      );
}

/// Fades [child] in when it appears, while it drops into place.
class NetraAppear extends StatelessWidget {
  const NetraAppear({Key? key, required this.child}) : super(key: key);

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: NetraMotion.of(context, NetraMotion.select),
        curve: NetraMotion.curve,
        builder: (_, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 8 * (value - 1)),
            child: child,
          ),
        ),
        child: child,
      );
}

/// Fades [child] in when [trigger] changes, but not when it first appears.
class NetraFade extends StatefulWidget {
  const NetraFade({
    Key? key,
    required this.trigger,
    this.duration = NetraMotion.quick,
    this.pause = Duration.zero,
    this.isSliver = false,
    required this.child,
  }) : super(key: key);

  final Object? trigger;
  final Duration duration;

  /// Changes that follow the last one sooner than this do not fade, so what
  /// changes all the time does not flicker.
  final Duration pause;

  /// Whether [child] is a sliver.
  final bool isSliver;
  final Widget child;

  @override
  State<NetraFade> createState() => _NetraFadeState();
}

class _NetraFadeState extends State<NetraFade>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, value: 1);
  late final _opacity =
      CurvedAnimation(parent: _controller, curve: NetraMotion.curve);
  DateTime? _changedAt;

  @override
  void didUpdateWidget(NetraFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger == widget.trigger) return;
    if (widget.pause > Duration.zero) {
      final now = DateTime.now();
      final last = _changedAt;
      _changedAt = now;
      if (last != null && now.difference(last) < widget.pause) return;
    }
    if (NetraMotion.isReduced(context)) return;
    _controller
      ..duration = widget.duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _opacity.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.isSliver
      ? SliverFadeTransition(opacity: _opacity, sliver: widget.child)
      : FadeTransition(opacity: _opacity, child: widget.child);
}

/// Runs once each time [count] changes. With [isBusy], it goes on until that
/// is over and then finishes its round.
class NetraRounds extends StatefulWidget {
  const NetraRounds({
    Key? key,
    required this.count,
    required this.duration,
    this.isBusy = false,
    required this.builder,
    required this.child,
  }) : super(key: key);

  /// Turns [child] around, such as a refresh icon.
  factory NetraRounds.turn({
    Key? key,
    required int count,
    required bool isBusy,
    required Widget child,
  }) =>
      NetraRounds(
        key: key,
        count: count,
        isBusy: isBusy,
        duration: const Duration(milliseconds: 600),
        builder: (value, child) =>
            Transform.rotate(angle: value * 2 * pi, child: child),
        child: child,
      );

  /// Moves [child] sideways and back, twice, to say no.
  factory NetraRounds.shake({
    Key? key,
    required int count,
    required Widget child,
  }) =>
      NetraRounds(
        key: key,
        count: count,
        duration: const Duration(milliseconds: 300),
        builder: (value, child) => Transform.translate(
          offset: Offset(6 * sin(value * 4 * pi), 0),
          child: child,
        ),
        child: child,
      );

  final int count;
  final bool isBusy;
  final Duration duration;
  final Widget Function(double value, Widget child) builder;
  final Widget child;

  @override
  State<NetraRounds> createState() => _NetraRoundsState();
}

class _NetraRoundsState extends State<NetraRounds>
    with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(vsync: this, duration: widget.duration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && widget.isBusy) _start();
        });

  void _start() {
    if (!NetraMotion.isReduced(context)) _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(NetraRounds oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count && !_controller.isAnimating) _start();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (_, child) => widget.builder(_controller.value, child!),
        child: widget.child,
      );
}

/// Copies [text], and shows a tick for a moment.
class NetraCopyButton extends StatefulWidget {
  const NetraCopyButton({
    Key? key,
    required this.instance,
    required this.tooltip,
    required this.text,
    this.size = 24,
  }) : super(key: key);

  final Netra instance;
  final String tooltip;

  /// Asked for when it is copied.
  final String Function() text;
  final double size;

  @override
  State<NetraCopyButton> createState() => _NetraCopyButtonState();
}

class _NetraCopyButtonState extends State<NetraCopyButton>
    with SingleTickerProviderStateMixin {
  /// Runs while the tick shows. It is a wait and not a movement, so it takes
  /// as long with reduced motion.
  late final AnimationController _tick;
  bool _isDone = false;

  @override
  void initState() {
    super.initState();
    // Not made on first use, as that can be in `dispose`, which is too late.
    _tick = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
      animationBehavior: AnimationBehavior.preserve,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _isDone = false);
        }
      });
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: widget.tooltip,
        onPressed: () {
          netraCopy(context, widget.instance, widget.text());
          setState(() => _isDone = true);
          _tick.forward(from: 0);
        },
        icon: AnimatedSwitcher(
          duration: NetraMotion.of(context, NetraMotion.select),
          switchInCurve: NetraMotion.curve,
          child: Icon(
            _isDone ? NetraIcons.check : NetraIcons.copy,
            key: ValueKey(_isDone),
            size: widget.size,
          ),
        ),
      );
}

/// Which entries have just arrived, so their rows can show it.
class NetraArrivals {
  final _new = <Object>{};
  int _running = 0;

  /// Marks [entries], unless there are many or the last ones still show it:
  /// a busy log must not flicker.
  void add(Iterable<Object> entries) {
    _new.clear();
    if (_running == 0 && entries.length <= 3) _new.addAll(entries);
  }
}

/// Tints the row of an [entry] that has just arrived, and lets that fade.
class NetraArrival extends StatefulWidget {
  const NetraArrival({
    Key? key,
    required this.entry,
    required this.arrivals,
    required this.child,
  }) : super(key: key);

  final Object entry;
  final NetraArrivals arrivals;
  final Widget child;

  @override
  State<NetraArrival> createState() => _NetraArrivalState();
}

class _NetraArrivalState extends State<NetraArrival>
    with SingleTickerProviderStateMixin {
  /// Null for a row that was only scrolled into view.
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (!widget.arrivals._new.remove(widget.entry)) return;
    widget.arrivals._running++;
    _controller = AnimationController(vsync: this)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.arrivals._running--;
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = _controller;
    if (controller == null || controller.duration != null) return;
    controller
      ..duration = NetraMotion.of(context, NetraMotion.arrive)
      ..forward();
  }

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null && !controller.isCompleted) {
      widget.arrivals._running--;
    }
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.child;
    final tint = Theme.of(context).colorScheme.secondaryContainer;
    return AnimatedBuilder(
      animation: controller,
      builder: (_, child) => ColoredBox(
        color: tint.withAlpha((255 * (1 - controller.value)).round()),
        child: child,
      ),
      // Keeps the touch colours above the tint.
      child: Material(type: MaterialType.transparency, child: widget.child),
    );
  }
}
