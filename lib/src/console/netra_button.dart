import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_gradients.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/netra.dart';

const double _size = 52;
const double _margin = 12;

/// The button that floats over the app and opens the console. It can be
/// dragged and rests at the nearest side.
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
  /// Where it is, from 0 to 1 of the free space, so it stays on screen when
  /// the phone turns.
  Offset _position = const Offset(1, 0.5);
  bool _isDragging = false;

  @override
  Widget build(BuildContext context) {
    final instance = widget.instance;
    final media = MediaQuery.of(context);
    final area = (media.padding + const EdgeInsets.all(_margin))
        .deflateRect(Offset.zero & media.size);
    final space = Size(
      (area.width - _size).clamp(1, double.infinity),
      (area.height - _size).clamp(1, double.infinity),
    );
    final theme = NetraShell.themeOf(context, instance);
    final colors = theme.colorScheme;
    final hasGradient = theme.extension<NetraGradients>() != null;

    return AnimatedPositioned(
      duration: _isDragging || media.disableAnimations
          ? Duration.zero
          : NetraMotion.settle,
      curve: NetraMotion.curve,
      left: area.left + _position.dx * space.width,
      top: area.top + _position.dy * space.height,
      width: _size,
      height: _size,
      child: ValueListenableBuilder<bool>(
        valueListenable: instance.button.isConsoleOpen,
        builder: (context, isOpen, child) => Offstage(
          offstage: isOpen,
          child: child,
        ),
        // Keeps the app behind it from being painted again with it.
        child: RepaintBoundary(
          child: GestureDetector(
            onPanStart: (_) => setState(() => _isDragging = true),
            onPanUpdate: (details) => setState(() {
              _position = Offset(
                (_position.dx + details.delta.dx / space.width).clamp(0, 1),
                (_position.dy + details.delta.dy / space.height).clamp(0, 1),
              );
            }),
            onPanEnd: (_) => _settle(),
            onPanCancel: _settle,
            child: Semantics(
              button: true,
              label: instance.strings.openConsole,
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
                              : () => instance.onRocketDoubleTapped!(context),
                          onLongPress: instance.onRocketLongPressed == null
                              ? null
                              : () => instance.onRocketLongPressed!(context),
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

  void _settle() => setState(() {
        _isDragging = false;
        _position = Offset(_position.dx < 0.5 ? 0 : 1, _position.dy);
      });
}
