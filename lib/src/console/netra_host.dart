import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:netra/src/console/netra_auth_screen.dart';
import 'package:netra/src/console/netra_button.dart';
import 'package:netra/src/netra.dart';

/// Puts the floating button and the console in a layer above the app. The
/// console has its own navigator, so the app's pages do not notice it.
class NetraHost extends StatefulWidget {
  const NetraHost({Key? key, required this.instance, required this.child})
      : super(key: key);

  final Netra instance;

  /// The app.
  final Widget child;

  @override
  State<NetraHost> createState() => NetraHostState();
}

class NetraHostState extends State<NetraHost> with WidgetsBindingObserver {
  final _app = GlobalKey();
  final _navigator = GlobalKey<NavigatorState>();

  bool _isOpen = false;

  /// Whether the console hides all of the app, which then is not painted.
  bool _isCovered = false;
  Route<void>? _console;

  /// Whether back closes something of Netra's, not a page of the app.
  bool get _ownsBack => _isOpen || widget.instance.button.isPanelOpen.value;

  /// What the app last told the platform about the back button.
  bool _appCanPop = false;

  @override
  void initState() {
    super.initState();
    _listenBeforeApp();
    widget.instance.button
      ..addHost(this)
      ..isPanelOpen.addListener(_onPanelChanged);
  }

  void _onPanelChanged() {
    // Also hides the app behind it from screen readers.
    setState(() {});
    _tellPlatformAboutBack();
  }

  void _tellPlatformAboutBack() =>
      NavigationNotification(canHandlePop: _ownsBack || _appCanPop)
          .dispatch(context);

  /// The back button goes to the first observer that wants it. The app itself
  /// started to listen earlier, and would close its page behind the console.
  void _listenBeforeApp() {
    final binding = WidgetsBinding.instance;
    final Object? app = context.findAncestorStateOfType<State<WidgetsApp>>();
    if (app is WidgetsBindingObserver && binding.removeObserver(app)) {
      binding
        ..addObserver(this)
        ..addObserver(app);
    } else {
      binding.addObserver(this);
    }
  }

  @override
  void didUpdateWidget(NetraHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.instance, widget.instance)) return;
    oldWidget.instance.button
      ..removeHost(this)
      ..isPanelOpen.removeListener(_onPanelChanged);
    widget.instance.button
      ..addHost(this)
      ..isPanelOpen.addListener(_onPanelChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.instance.button
      ..removeHost(this)
      ..isPanelOpen.removeListener(_onPanelChanged);
    super.dispose();
  }

  /// Opens the console. Completes when it is closed.
  Future<void> open() async {
    if (_console?.isActive ?? false) return;
    if (!_isOpen) {
      setState(() => _isOpen = true);
      _tellPlatformAboutBack();
      // Its navigator is there after the next frame.
      final ready = Completer<void>();
      SchedulerBinding.instance.addPostFrameCallback((_) => ready.complete());
      SchedulerBinding.instance.ensureVisualUpdate();
      await ready.future;
      if (!mounted) return;
    }
    final navigator = _navigator.currentState;
    // A second call may have waited for the same frame.
    if (navigator == null || (_console?.isActive ?? false)) return;

    final route = MaterialPageRoute<void>(
      builder: (_) => NetraAuthScreen(widget.instance),
      settings: const RouteSettings(name: '/netra_auth'),
    );
    _console = route;
    final popped = navigator.push(route);
    route.animation!.addStatusListener((status) {
      if (identical(_console, route)) {
        _setCovered(status == AnimationStatus.completed);
      }
    });
    _setCovered(route.animation!.isCompleted);
    unawaited(route.completed.then((_) => _onClosed(route)));
    await popped;
  }

  void _setCovered(bool isCovered) {
    if (!mounted || _isCovered == isCovered) return;
    setState(() => _isCovered = isCovered);
  }

  void _onClosed(Route<void> route) {
    // It may have been opened again while it was on its way out.
    if (!mounted || !identical(_console, route)) return;
    _console = null;
    setState(() {
      _isOpen = false;
      _isCovered = false;
    });
    _tellPlatformAboutBack();
  }

  void close() => _navigator.currentState?.popUntil((route) => route.isFirst);

  /// A context below the app's own navigator, where dialogs and pages can be
  /// opened. Null in an app without one.
  BuildContext? get appContext {
    final navigators = _appNavigators();
    return navigators.isEmpty ? null : navigators.first.overlay?.context;
  }

  /// The app's navigators, the outermost first.
  List<NavigatorState> _appNavigators() {
    final found = <NavigatorState>[];
    void visit(Element element) {
      if (element is StatefulElement && element.state is NavigatorState) {
        found.add(element.state as NavigatorState);
      }
      element.visitChildren(visit);
    }

    _app.currentContext?.visitChildElements(visit);
    return found;
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_ownsBack) return false;
    if (!_isOpen) {
      widget.instance.button.isPanelOpen.value = false;
      return true;
    }
    await _navigator.currentState?.maybePop();
    return true;
  }

  /// Android's back gesture goes to every page that accepts it, also to those
  /// of the app behind the console. A page with a history of its own does not
  /// accept it, so they get one while Flutter asks around.
  ///
  /// Takes an [Object], as Flutter 3.16 has no such event.
  // ignore: annotate_overrides
  bool handleStartBackGesture(Object event) {
    if (!_ownsBack) return false;
    final entries = <LocalHistoryEntry>[];
    for (final navigator in _appNavigators()) {
      Route<dynamic>? top;
      navigator.popUntil((route) {
        top = route;
        return true;
      });
      final route = top;
      if (route is! ModalRoute<dynamic>) continue;
      final entry = LocalHistoryEntry(impliesAppBarDismissal: false);
      route.addLocalHistoryEntry(entry);
      entries.add(entry);
    }
    scheduleMicrotask(() {
      for (final entry in entries) {
        entry.remove();
      }
    });
    return false;
  }

  bool _onAppNavigation(NavigationNotification notification) {
    _appCanPop = notification.canHandlePop;
    // While the console or the panel is open, back belongs to it.
    return _ownsBack;
  }

  @override
  Widget build(BuildContext context) {
    final button = widget.instance.button;
    return Stack(
      fit: StackFit.expand,
      alignment: Alignment.topLeft,
      children: [
        Offstage(
          offstage: _isCovered,
          child: ExcludeSemantics(
            excluding: _ownsBack,
            child: ExcludeFocus(
              excluding: _isOpen,
              child: NotificationListener<NavigationNotification>(
                onNotification: _onAppNavigation,
                // Keeps the app from being painted again with the button.
                child: RepaintBoundary(key: _app, child: widget.child),
              ),
            ),
          ),
        ),
        if (_isOpen)
          NotificationListener<NavigationNotification>(
            onNotification: (_) => true,
            // The app's hero controller cannot serve a second navigator.
            child: HeroControllerScope.none(
              child: Navigator(
                key: _navigator,
                // An empty page, so the console can slide in over the app.
                onGenerateRoute: (_) => PageRouteBuilder<void>(
                  opaque: false,
                  settings: const RouteSettings(name: '/netra_base'),
                  pageBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ValueListenableBuilder<NetraHostState?>(
          valueListenable: button.host,
          builder: (_, host, __) => ValueListenableBuilder<bool>(
            valueListenable: button.isVisible,
            builder: (_, isVisible, __) => isVisible && identical(host, this)
                ? NetraButton(widget.instance)
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
