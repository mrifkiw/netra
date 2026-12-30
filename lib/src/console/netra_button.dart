import 'dart:math';

import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_button_controller.dart';
import 'package:netra/src/console/netra_cutout.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_gradients.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/netra_notch.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/netra.dart';

const double _size = 52;
const double _margin = 12;

/// The button that floats over the app and opens the console. It can be
/// dragged and rests at the nearest side. On a phone with a small cutout it is
/// a [NetraNotch] instead.
class NetraButton extends StatefulWidget {
  final Netra instance;

  const NetraButton(
    this.instance, {
    Key? key,
  }) : super(key: key);

  @override
  State<NetraButton> createState() => _NetraButtonState();
}

class _NetraButtonState extends State<NetraButton> {
  /// Where it is while it is dragged. Kept from 0 to 1 of the free space, so it
  /// stays on screen when the phone turns.
  Offset? _drag;

  NetraButtonController get _controller => widget.instance.button;

  /// Below the app's navigator, so the app's callbacks can open a dialog.
  BuildContext get _appContext =>
      _controller.currentHost?.appContext ?? context;

  @override
  void dispose() {
    // Its overlay may be gone together with the app's old pages.
    _controller.syncLater();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cutout =
        widget.instance.notch ? netraCutoutOf(MediaQuery.of(context)) : null;
    if (cutout != null) {
      return Positioned.fill(
        child: NetraNotch(
          widget.instance,
          cutout: cutout,
          appContext: () => _appContext,
        ),
      );
    }
    return ValueListenableBuilder<Offset>(
      valueListenable: _controller.position,
      builder: (context, position, _) =>
          _positioned(context, _drag ?? position),
    );
  }

  Widget _positioned(BuildContext context, Offset position) {
    final instance = widget.instance;
    final media = MediaQuery.of(context);
    // The keyboard replaces the padding below it. The place stays the same
    // without one, so the button returns when it closes.
    final area = (media.viewPadding + const EdgeInsets.all(_margin))
        .deflateRect(Offset.zero & media.size);
    final space = Size(
      (area.width - _size).clamp(1, double.infinity),
      (area.height - _size).clamp(1, double.infinity),
    );
    final aboveKeyboard =
        media.size.height - media.viewInsets.bottom - _margin - _size;
    final top = max(
      area.top,
      min(area.top + position.dy * space.height, aboveKeyboard),
    );
    final theme = NetraShell.themeOf(context, instance);
    final colors = theme.colorScheme;
    final hasGradient = theme.extension<NetraGradients>() != null;

    return AnimatedPositioned(
      duration: _drag != null || NetraMotion.isReduced(context)
          ? Duration.zero
          : NetraMotion.settle,
      curve: NetraMotion.curve,
      left: area.left + position.dx * space.width,
      top: top,
      width: _size,
      height: _size,
      child: ValueListenableBuilder<bool>(
        valueListenable: _controller.isConsoleOpen,
        builder: (context, isOpen, child) => Offstage(
          offstage: isOpen,
          child: child,
        ),
        // Keeps the app behind it from being painted again with it.
        child: RepaintBoundary(
          child: GestureDetector(
            // From where it is seen, which may be above the keyboard.
            onPanStart: (_) => setState(
              () => _drag = Offset(
                position.dx,
                ((top - area.top) / space.height).clamp(0, 1),
              ),
            ),
            onPanUpdate: (details) => setState(() {
              final drag = _drag ?? position;
              _drag = Offset(
                (drag.dx + details.delta.dx / space.width).clamp(0, 1),
                (drag.dy + details.delta.dy / space.height).clamp(0, 1),
              );
            }),
            onPanEnd: (_) => _settle(),
            onPanCancel: _settle,
            child: ValueListenableBuilder<int>(
              valueListenable: _controller.newProblems,
              builder: (context, problems, child) => Semantics(
                // Otherwise the whole layer becomes the button.
                container: true,
                button: true,
                label: [
                  instance.strings.openConsole,
                  if (problems > 0) instance.strings.newProblems(problems),
                ].join(', '),
                child: Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    child!,
                    if (problems > 0)
                      PositionedDirectional(
                        top: -6,
                        end: -6,
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: NetraAppear(
                              child: _Badge(problems, theme: theme),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              child: NetraPress(
                scale: .94,
                child: Material(
                  color: colors.inverseSurface,
                  elevation: 4,
                  // The edge keeps it apart from a dark app.
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: colors.onInverseSurface.withAlpha(64),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Theme(
                    data: theme,
                    child: NetraGradientBox(
                      NetraGradient.samudra,
                      // Ripples show only on a material above the gradient.
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          onTap: () => instance.openConsole(context),
                          // Only when used: waiting for a second tap delays the
                          // first.
                          onDoubleTap: instance.onRocketDoubleTapped == null
                              ? null
                              : () =>
                                  instance.onRocketDoubleTapped!(_appContext),
                          onLongPress: instance.onRocketLongPressed == null
                              ? null
                              : () =>
                                  instance.onRocketLongPressed!(_appContext),
                          child: Icon(
                            NetraIcons.terminal,
                            size: 26,
                            color: hasGradient
                                ? NetraGradient.samudra.foreground
                                : colors.onInverseSurface,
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
      ),
    );
  }

  void _settle() {
    final drag = _drag;
    if (drag == null) return;
    setState(() => _drag = null);
    _controller.position.value = Offset(drag.dx < 0.5 ? 0 : 1, drag.dy);
  }
}

/// How many problems are new.
class _Badge extends StatelessWidget {
  const _Badge(this.count, {required this.theme});

  final int count;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: ShapeDecoration(
        color: colors.error,
        // Keeps it apart from the button and the app.
        shape: StadiumBorder(
          side: BorderSide(
            color: colors.onError,
            width: 1.5,
            strokeAlign: BorderSide.strokeAlignOutside,
          ),
        ),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          count > 9 ? '9+' : '$count',
          style: theme.textTheme.labelMedium!.copyWith(
            color: colors.onError,
            fontSize: 12,
            height: 1.2,
            fontWeight: FontWeight.w700,
            fontFeatures: netraTabular,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
