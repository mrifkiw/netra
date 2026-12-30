import 'dart:math';

import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_button_controller.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/netra_theme.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/extensions/entry_extensions.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/netra.dart';

/// Narrow, to keep clear of the clock and the battery.
const double _startWidth = 40;
const double _endWidth = 24;
const double _rim = 3;

/// How far the closed pill can be touched below the status bar, as the system
/// may keep the touches on the bar itself.
const double _reachBelowStatusBar = 20;

/// The floating button on a phone with a small cutout: a black pill around the
/// camera, so the two look like one shape. A tap opens a panel below it.
///
/// Fills its parent. Only the pill and the open panel take touches.
class NetraNotch extends StatefulWidget {
  const NetraNotch(
    this.instance, {
    Key? key,
    required this.cutout,
    required this.appContext,
  }) : super(key: key);

  final Netra instance;
  final Rect cutout;

  /// For the app's callbacks.
  final BuildContext Function() appContext;

  @override
  State<NetraNotch> createState() => _NetraNotchState();
}

class _NetraNotchState extends State<NetraNotch> {
  NetraButtonController get _controller => widget.instance.button;

  @override
  void dispose() {
    _controller.closePanelLater();
    super.dispose();
  }

  void _setOpen(bool isOpen) => _controller.isPanelOpen.value = isOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([
          _controller.isPanelOpen,
          _controller.isConsoleOpen,
          _controller.newProblems,
        ]),
        builder: (context, _) => Offstage(
          offstage: _controller.isConsoleOpen.value,
          child: _layer(context, isOpen: _controller.isPanelOpen.value),
        ),
      );

  Widget _layer(BuildContext context, {required bool isOpen}) {
    final instance = widget.instance;
    final media = MediaQuery.of(context);
    final cutout = widget.cutout;
    final top = max(0.0, cutout.top - _rim);
    final height = cutout.bottom + _rim - top;
    final offCentre = cutout.center.dx - media.size.width / 2;
    final reach = isOpen
        ? 0.0
        : max(
            0.0,
            media.viewPadding.top + _reachBelowStatusBar - top - height,
          );
    final onDoubleTap = instance.onRocketDoubleTapped;
    final onLongPress = instance.onRocketLongPressed;

    return Stack(
      children: [
        if (isOpen)
          Positioned.fill(
            child: Semantics(
              button: true,
              label: instance.strings.closePanel,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _setOpen(false),
              ),
            ),
          ),
        Positioned(
          top: top,
          left: 0,
          right: 0,
          child: Padding(
            // One side of the closed pill is wider. This keeps the gap between
            // them on the cutout.
            padding: isOpen
                ? EdgeInsets.zero
                : EdgeInsets.only(
                    right: _startWidth - _endWidth - 2 * offCentre,
                  ),
            child: Align(
              alignment: Alignment.topCenter,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: isOpen ? null : () => _setOpen(true),
                // Only when used: waiting for a second tap delays the first.
                onDoubleTap: isOpen || onDoubleTap == null
                    ? null
                    : () => onDoubleTap(widget.appContext()),
                onLongPress: isOpen || onLongPress == null
                    ? null
                    : () => onLongPress(widget.appContext()),
                child: Padding(
                  padding: EdgeInsets.only(bottom: reach),
                  // Keeps the app behind it from being painted again with it.
                  child: RepaintBoundary(
                    child: Theme(
                      // Black like the camera, also in a light app.
                      data: NetraTheme.dark,
                      child: Material(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(28),
                        clipBehavior: Clip.antiAlias,
                        child: AnimatedSize(
                          duration: NetraMotion.of(context, NetraMotion.sheet),
                          curve: NetraMotion.curve,
                          alignment: Alignment.topCenter,
                          child: isOpen
                              ? _Panel(
                                  instance,
                                  top: height,
                                  onOpenConsole: () {
                                    _setOpen(false);
                                    instance.openConsole(this.context);
                                  },
                                )
                              : _Pill(
                                  instance,
                                  height: height,
                                  gap: cutout.width,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// What shows beside the camera: the environment and the new problems.
class _Pill extends StatelessWidget {
  const _Pill(this.instance, {required this.height, required this.gap});

  final Netra instance;
  final double height;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final strings = instance.strings;
    final problems = instance.button.newProblems.value;
    final environment = instance.environments?.active;
    final style = theme.textTheme.labelMedium!.copyWith(
      color: colors.onSurface,
      fontSize: 12,
      height: 1.2,
      fontWeight: FontWeight.w700,
      fontFeatures: netraTabular,
    );
    final icon = Icon(NetraIcons.terminal, size: 16, color: colors.onSurface);

    return Semantics(
      container: true,
      button: true,
      label: [
        strings.title,
        if (environment != null) environment.name,
        if (problems > 0) strings.newProblems(problems),
      ].join(', '),
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          // The hardware does not mirror, and neither do the clock's sides.
          textDirection: TextDirection.ltr,
          children: [
            SizedBox(
              width: _startWidth,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, right: 2),
                child: environment == null
                    ? icon
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        // There is no room to grow. The panel has the name in
                        // the system's text size.
                        child: Text(
                          environment.label,
                          textScaler: TextScaler.noScaling,
                          style: style,
                        ),
                      ),
              ),
            ),
            SizedBox(width: gap),
            SizedBox(
              width: _endWidth,
              child: problems > 0
                  ? Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Center(
                        child: NetraAppear(
                          child: Text(
                            problems > 9 ? '9+' : '$problems',
                            textScaler: TextScaler.noScaling,
                            style: style.copyWith(color: colors.error),
                          ),
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// The environment, the new problems, the last request and the way into the
/// console.
class _Panel extends StatelessWidget {
  const _Panel(this.instance, {required this.top, required this.onOpenConsole});

  final Netra instance;

  /// Kept free for the camera.
  final double top;
  final VoidCallback onOpenConsole;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final strings = instance.strings;
    final screen = MediaQuery.sizeOf(context);
    final problems = instance.button.newProblems.value;
    final environment = instance.environments?.active;

    return SizedBox(
      width: min(360, screen.width - 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: screen.height * .7),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, top + 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                environment?.name ?? strings.title,
                style: theme.textTheme.titleMedium!
                    .copyWith(color: colors.onSurface),
              ),
              if (problems > 0)
                Text(
                  strings.newProblems(problems),
                  style:
                      theme.textTheme.bodyMedium!.copyWith(color: colors.error),
                ),
              // Addresses stay behind the password.
              if (!instance.isLocked)
                ValueListenableBuilder<List<NetraEntry>>(
                  valueListenable: instance.logs,
                  builder: (context, entries, _) =>
                      _lastRequest(theme, entries),
                ),
              const SizedBox(height: 16),
              NetraPress(
                child: FilledButton(
                  style: FilledButton.styleFrom(minimumSize: netraButtonSize),
                  onPressed: onOpenConsole,
                  child: Text(strings.openConsole),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lastRequest(ThemeData theme, List<NetraEntry> entries) {
    final colors = theme.colorScheme;
    final requests = entries.whereType<NetworkNetraEntry>();
    if (requests.isEmpty) return const SizedBox.shrink();
    final last = requests.first;
    final uri = Uri.tryParse(last.request.url);
    final path = uri == null || uri.path.isEmpty ? last.request.url : uri.path;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${last.request.method.toUpperCase()} $path',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: netraCode(theme),
          ),
          Text(
            [
              last.response.statusCode?.toString() ??
                  last.response.error ??
                  instance.strings.noResponse,
              if (last.hasDuration) last.asReadableDuration,
            ].join(' · '),
            style: theme.textTheme.bodySmall!.copyWith(
              color: last.isProblem ? colors.error : colors.onSurfaceVariant,
              fontFeatures: netraTabular,
            ),
          ),
        ],
      ),
    );
  }
}
