import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:netra/src/console/netra_button.dart';
import 'package:netra/src/netra.dart';

/// Owns the floating button of a [Netra] instance.
class NetraButtonController {
  NetraButtonController(this._netra) {
    isHidden.addListener(_sync);
  }

  final Netra _netra;

  /// Whether someone hid the button. It then stays hidden, even when `attach`
  /// runs again, until this is false.
  ///
  /// To keep the choice after a restart, set it from your own storage at
  /// startup, and listen to it to save changes.
  final ValueNotifier<bool> isHidden = ValueNotifier(false);

  /// Whether the button is shown, or about to be on the next frame.
  final ValueNotifier<bool> isVisible = ValueNotifier(false);

  /// Whether the console is open. The button makes way for it.
  final ValueNotifier<bool> isConsoleOpen = ValueNotifier(false);

  OverlayState? _overlay;
  OverlayEntry? _entry;
  bool _isInserted = false;
  bool _wanted = false;

  /// Shows the button, unless [isHidden] or the app turned it off.
  void show(BuildContext context) {
    _overlay = _overlayOf(context) ?? _overlay;
    _wanted = true;
    _sync();
  }

  /// Shows the button even if someone hid it, for when they ask for it back.
  void reveal(BuildContext context) {
    isHidden.value = false;
    show(context);
  }

  /// Removes the button until [show] is called again.
  void hide() {
    _wanted = false;
    _sync();
  }

  static OverlayState? _overlayOf(BuildContext context) {
    // The context of a navigator's key is above the overlay it creates.
    if (context is StatefulElement && context.state is NavigatorState) {
      return (context.state as NavigatorState).overlay;
    }
    return Overlay.maybeOf(context, rootOverlay: true);
  }

  void _sync() {
    final overlay = _overlay;
    final show = _wanted &&
        !isHidden.value &&
        _netra.enabled &&
        _netra.floatingButton &&
        overlay != null &&
        overlay.mounted;

    if (!show || _entryOverlay != overlay) _remove();
    if (show && _entry == null) _insert(overlay);
    isVisible.value = _entry != null;
  }

  OverlayState? _entryOverlay;

  void _insert(OverlayState overlay) {
    final entry = OverlayEntry(builder: (_) => NetraButton(_netra));
    _entry = entry;
    _entryOverlay = overlay;

    // Inserting during a build throws, so wait for the frame to finish.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!identical(_entry, entry)) return;
      if (!overlay.mounted) return _sync();

      overlay.insert(entry);
      _isInserted = true;
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  void _remove() {
    final entry = _entry;
    if (entry == null) return;
    if (_isInserted) entry.remove();
    entry.dispose();
    _entry = null;
    _entryOverlay = null;
    _isInserted = false;
  }

  /// Called from screen lifecycle methods, so the update waits for the frame.
  void setConsoleOpen(bool isOpen) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      isConsoleOpen.value = isOpen;
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }
}
