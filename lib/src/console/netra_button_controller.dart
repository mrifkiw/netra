import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:netra/src/console/netra_button.dart';
import 'package:netra/src/console/netra_host.dart';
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

  /// Where the button rests, from 0 to 1 of the free space. It changes when a
  /// drag ends, and can be saved like [isHidden].
  final ValueNotifier<Offset> position = ValueNotifier(const Offset(1, 0.5));

  /// Whether the button is shown, or about to be on the next frame.
  final ValueNotifier<bool> isVisible = ValueNotifier(false);

  /// Whether the console is open. The button makes way for it.
  final ValueNotifier<bool> isConsoleOpen = ValueNotifier(false);

  /// Whether the panel of the notch is open. Used by Netra itself.
  final ValueNotifier<bool> isPanelOpen = ValueNotifier(false);

  final _problems = _ProblemCount();

  /// How many warnings, errors and failed requests came since the console was
  /// last open.
  ValueListenable<int> get newProblems => _problems;

  /// The layer that `Netra.builder` puts above the app. Used by Netra itself.
  final ValueNotifier<NetraHostState?> host = ValueNotifier(null);

  /// More than one while an app replaces its `MaterialApp`. The last one counts.
  final _hosts = <NetraHostState>[];

  /// The host to use now: [host] follows after the frame.
  NetraHostState? get currentHost => _hosts.isEmpty ? null : _hosts.last;

  OverlayState? _overlay;
  OverlayEntry? _entry;
  bool _isInserted = false;

  /// Null until the app says something about it. With a host, the button then
  /// shows in every build but release.
  bool? _wanted;

  /// Shows the button, unless [isHidden] or the app turned it off.
  ///
  /// Without `Netra.builder` it needs a [context] below the app's navigator.
  void show([BuildContext? context]) {
    if (context != null) _overlay = _overlayOf(context) ?? _overlay;
    _wanted = true;
    _sync();
  }

  /// Shows the button even if someone hid it, for when they ask for it back.
  void reveal([BuildContext? context]) {
    isHidden.value = false;
    show(context);
  }

  /// Removes the button until [show] is called again.
  void hide() {
    _wanted = false;
    _sync();
  }

  /// Keeps the button away unless something already asked for it.
  void hideByDefault() {
    _wanted ??= false;
    _sync();
  }

  /// Called from widget lifecycle methods, so the update waits for the frame.
  void addHost(NetraHostState host) {
    _hosts.add(host);
    syncLater();
  }

  void removeHost(NetraHostState host) {
    _hosts.remove(host);
    syncLater();
  }

  static OverlayState? _overlayOf(BuildContext context) {
    // The context of a navigator's key is above the overlay it creates.
    if (context is StatefulElement && context.state is NavigatorState) {
      return (context.state as NavigatorState).overlay;
    }
    return Overlay.maybeOf(context, rootOverlay: true);
  }

  /// Looks again after this frame, for example because the app's overlay went
  /// away.
  void syncLater() {
    SchedulerBinding.instance
      ..addPostFrameCallback((_) => _sync())
      ..ensureVisualUpdate();
  }

  void _sync() {
    // The host listens, and cannot be told while widgets are being built.
    if ((currentHost != null || this.host.value != null) &&
        SchedulerBinding.instance.schedulerPhase ==
            SchedulerPhase.persistentCallbacks) {
      return syncLater();
    }
    final overlay = _overlay;
    final host = currentHost;
    final show = (_wanted ?? (host != null && !kReleaseMode)) &&
        !isHidden.value &&
        _netra.enabled &&
        _netra.floatingButton;
    final inOverlay =
        show && host == null && overlay != null && overlay.mounted;

    if (!inOverlay || _entryOverlay != overlay) _remove();
    if (inOverlay && _entry == null) _insert(overlay);
    this.host.value = host;
    isVisible.value = _entry != null || (show && host != null);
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
      if (isOpen) isPanelOpen.value = false;
      _problems.reset();
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  /// Called when the notch goes away, for example because the phone turned.
  void closePanelLater() {
    if (!isPanelOpen.value) return;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) => isPanelOpen.value = false)
      ..ensureVisualUpdate();
  }

  /// Counts a problem, unless someone is looking at the console.
  void addProblem() {
    if (!isConsoleOpen.value) _problems.add();
  }

  void clearProblems() => _problems.reset();
}

/// Tells its listeners at most once per frame, and never during a build.
class _ProblemCount extends ChangeNotifier implements ValueListenable<int> {
  int _value = 0;
  bool _isScheduled = false;

  @override
  int get value => _value;

  void add() => _set(_value + 1);

  void reset() => _set(0);

  void _set(int value) {
    if (_value == value) return;
    _value = value;
    if (_isScheduled || !hasListeners) return;
    _isScheduled = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _isScheduled = false;
        notifyListeners();
      })
      ..ensureVisualUpdate();
  }
}
