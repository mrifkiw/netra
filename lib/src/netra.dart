import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_auth_screen.dart';
import 'package:netra/src/console/netra_button_controller.dart';
import 'package:netra/src/console/netra_host.dart';
import 'package:netra/src/console/netra_strings.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/extensions/route_extensions.dart';
import 'package:netra/src/models/navigation_action.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_environment.dart';
import 'package:netra/src/models/netra_inspector.dart';
import 'package:netra/src/models/netra_level.dart';
import 'package:netra/src/models/netra_network_capture.dart';
import 'package:netra/src/models/netra_tab.dart';
import 'package:netra/src/models/netra_tool.dart';
import 'package:netra/src/redaction/netra_redactor.dart';
import 'package:netra/src/store/netra_logs.dart';

class Netra {
  /// Whether Netra does anything. When false it stores nothing and the
  /// console does not open, so calls can stay in the code of every build.
  final bool enabled;

  /// Guards the console. Null: no password.
  final String? password;

  /// Skips [password]. By default it is skipped in debug and profile builds.
  final bool ignorePassword;

  final Function(String data)? onShare;
  final Function(String data)? onExport;

  /// How many entries are kept; the oldest go first.
  final int logBufferLength;

  final Function(BuildContext context)? onRocketLongPressed;
  final Function(BuildContext context)? onRocketDoubleTapped;

  /// Whether to stop writing to the IDE's debug console as well.
  final bool disableDebugConsoleLogs;

  @Deprecated('Use tabs or tools instead')
  final Widget? customTab;

  final List<NetraTool> _tools;

  /// Your own screens, opened from the console.
  late final List<NetraTool> tools = [
    ..._tools,
    // ignore: deprecated_member_use_from_same_package
    if (customTab != null)
      NetraTool(
        label: strings.customTool,
        icon: NetraIcons.extension,
        // ignore: deprecated_member_use_from_same_package
        builder: (_) => customTab!,
      ),
  ];

  /// The console's tabs, in order. It opens with the first one.
  ///
  /// To add some of your own, use `[...NetraTab.defaults, NetraTab(...)]`.
  final List<NetraTab> tabs;

  /// The environments the console can switch the app to. Null: no switcher.
  final NetraEnvironments? environments;

  /// The console's theme. Null: Netra's own, light or dark like the app. Use
  /// `Theme.of` for the app's theme.
  final ThemeData Function(BuildContext context)? theme;

  /// The console's texts.
  final NetraStrings strings;

  /// Whether there is a floating button at all. When false, open the console
  /// with [openConsole].
  final bool floatingButton;

  /// Whether the floating button becomes a pill around the camera, on phones
  /// with a Dynamic Island or a centred camera hole. Other screens, and
  /// landscape, keep the button.
  final bool notch;

  /// How much of each request is kept.
  final NetraNetworkCapture networkCapture;

  /// Hides secrets before anything is stored.
  final NetraRedactor redactor;

  /// About how many characters are kept of one message, value or body.
  final int maxContentLength;

  Netra({
    this.enabled = true,
    this.password,
    this.ignorePassword = !kReleaseMode,
    this.onShare,
    this.onExport,
    this.onRocketLongPressed,
    this.onRocketDoubleTapped,
    this.logBufferLength = 2500,
    this.disableDebugConsoleLogs = false,
    @Deprecated('Use tabs or tools instead') this.customTab,
    List<NetraTool> tools = const [],
    this.tabs = NetraTab.defaults,
    this.environments,
    this.theme,
    this.strings = const NetraStrings(),
    this.floatingButton = true,
    this.notch = true,
    this.networkCapture = NetraNetworkCapture.summary,
    this.maxContentLength = 100000,
    NetraRedactor? redactor,
  })  : assert(tabs.isNotEmpty, 'The console needs at least one tab.'),
        redactor = redactor ?? NetraRedactor(),
        _tools = tools;

  /// Controls the floating button that opens the console.
  late final NetraButtonController button = NetraButtonController(this);

  /// The stored entries. Listen to it to follow them.
  late final NetraLogs logs = NetraLogs(logBufferLength);

  /// Whether [password] is in use.
  bool get hasPassword => password != null && !ignorePassword;

  /// Whether the console asks for [password] when it opens.
  bool get isLocked => hasPassword && !_unlocked;
  bool _unlocked = false;

  /// Unlocks the console until [lock] or a restart. Returns whether
  /// [attempt] was right.
  bool unlock(String attempt) {
    if (attempt == password) _unlocked = true;
    return !isLocked;
  }

  /// Makes the console ask for the password again.
  void lock() => _unlocked = false;

  /// `developer.log` does nothing in release builds, so don't prepare text
  /// for it there.
  bool get _writesToIde => !disableDebugConsoleLogs && !kReleaseMode;

  void _ide(String message, {StackTrace? stackTrace}) =>
      developer.log(message, name: 'netra', stackTrace: stackTrace);

  @Deprecated('Use netra.log() instead')
  void info(
    Object? message, {
    bool write = true,
    String? source,
  }) =>
      log(message, write: write, source: source);

  @Deprecated('Use netra.log() instead')
  void error(
    Object? message, {
    StackTrace? stackTrace,
    bool write = true,
  }) =>
      log(
        message,
        level: NetraLevel.error,
        stackTrace: stackTrace,
        write: write,
      );

  /// Logs [message]. With [write] false it only goes to the IDE.
  ///
  /// The [level] is info, or error when there is a [stackTrace].
  void log(
    Object? message, {
    bool write = true,
    StackTrace? stackTrace,
    String? source,
    NetraLevel? level,
  }) {
    if (!enabled || (!write && !_writesToIde)) return;
    try {
      final text = redactor.limitedText('$message', maxContentLength);
      if (_writesToIde) _ide(text, stackTrace: stackTrace);
      if (write) {
        _add(
          PlainNetraEntry(
            text,
            source: source,
            level: level ??
                (stackTrace == null ? NetraLevel.info : NetraLevel.error),
            stackTrace: stackTrace?.toString(),
          ),
        );
      }
    } catch (_) {}
  }

  void _add(NetraEntry entry) {
    logs.add(entry);
    if (entry.isProblem) button.addProblem();
  }

  bool _capturesErrors = false;

  /// Records the errors that nothing in the app catches, and passes them on to
  /// the handlers that were there before.
  ///
  /// Call it after `WidgetsFlutterBinding.ensureInitialized()` and after setting
  /// up a crash reporter, which may replace the handlers.
  void captureErrors() {
    if (!enabled || _capturesErrors) return;
    _capturesErrors = true;

    final onFlutterError = FlutterError.onError;
    FlutterError.onError = (details) {
      _uncaught(
        () => details.exceptionAsString(),
        details.stack,
        source: details.library,
        // Flutter calls these unimportant, such as an image that did not load.
        level: details.silent ? NetraLevel.warning : NetraLevel.error,
      );
      onFlutterError?.call(details);
    };

    final dispatcher = PlatformDispatcher.instance;
    final onError = dispatcher.onError;
    dispatcher.onError = (error, stackTrace) {
      _uncaught(() => '$error', stackTrace);
      return onError?.call(error, stackTrace) ?? false;
    };
  }

  /// Does not write to the IDE, where Flutter already reports them.
  void _uncaught(
    String Function() message,
    StackTrace? stackTrace, {
    String? source,
    NetraLevel level = NetraLevel.error,
  }) {
    try {
      _add(
        PlainNetraEntry(
          redactor.limitedText(message(), maxContentLength),
          source: source,
          level: level,
          stackTrace: stackTrace?.toString(),
        ),
      );
    } catch (_) {}
  }

  /// Logs a request. Call it for clients other than Dio.
  void network({
    required NetworkRequestNetraEntry request,
    required NetworkResponseNetraEntry response,
    @Deprecated('Has no effect: a request is one entry in the console')
    bool write = true,
  }) {
    if (!enabled) return;
    try {
      final entry = _safeRequest(request, response);
      _add(entry);
      if (_writesToIde) _ide('$entry');
    } catch (_) {}
  }

  NetworkNetraEntry _safeRequest(
    NetworkRequestNetraEntry request,
    NetworkResponseNetraEntry response,
  ) {
    final full = networkCapture == NetraNetworkCapture.full;
    final body = response.body;
    return NetworkNetraEntry(
      capture: networkCapture,
      request: NetworkRequestNetraEntry(
        method: request.method,
        url: redactor.url(request.url, keepQuery: full),
        headers: full ? _safeHeaders(request.headers) : null,
        body: full ? _safeBody(request.body) : null,
        sentAt: request.sentAt,
      ),
      response: NetworkResponseNetraEntry(
        statusCode: response.statusCode,
        headers: full
            ? _safeHeaders(response.headers)
                ?.map((key, value) => MapEntry(key, '$value'))
            : null,
        body: full ? _safeBody(body) : null,
        receivedAt: response.receivedAt,
        error: response.error,
        size: response.size ??
            (body is String
                ? body.length
                : body is List<int>
                    ? body.length
                    : null),
      ),
    );
  }

  Map<String, dynamic>? _safeHeaders(Map<String, dynamic>? headers) =>
      headers == null
          ? null
          : redactor.value(headers, maxLength: maxContentLength)
              as Map<String, Object?>;

  Object? _safeBody(Object? body) =>
      redactor.value(body, maxLength: maxContentLength);

  void navigation({
    required Route<dynamic>? route,
    required Route<dynamic>? previousRoute,
    required NavigationAction action,
  }) {
    if (!enabled) return;
    try {
      // The console's own screens.
      if ([route.routeName, previousRoute.routeName]
          .any((name) => name.startsWith('/netra_'))) {
        return;
      }

      final entry = NavigatorNetraEntry(
        routeName: redactor.url(route.routeName),
        previousRouteName: previousRoute == null
            ? null
            : redactor.url(previousRoute.routeName),
        action: action,
        arguments: redactor.value(
          route?.settings.arguments,
          maxLength: maxContentLength,
        ),
      );
      logs.add(entry);
      if (_writesToIde) _ide(entry.message);
    } catch (_) {}
  }

  /// Logs a storage access. The value is hidden when [target] is a sensitive
  /// key, such as `access_token`.
  void database({
    required String target,
    required Object? value,
    required String source,
  }) {
    if (!enabled) return;
    try {
      final safe = redactor.value(
        value,
        key: target,
        maxLength: maxContentLength,
      );
      logs.add(DatabaseNetraEntry(target: target, value: safe, source: source));
      if (_writesToIde) _ide('$source: $target → $safe');
    } catch (_) {}
  }

  /// Puts Netra in a layer above the whole app. Pass it to the builder of
  /// `MaterialApp`, `CupertinoApp` or `WidgetsApp`:
  ///
  /// ```dart
  /// MaterialApp(builder: netra.builder, home: const HomePage())
  /// ```
  ///
  /// The floating button then shows in debug and profile builds. In release
  /// builds it waits for [attach] or a `NetraMagicalTap`.
  Widget builder(BuildContext context, Widget? child) {
    final app = child ?? const SizedBox.shrink();
    return enabled ? NetraHost(instance: this, child: app) : app;
  }

  /// Shows the floating button, unless someone hid it.
  ///
  /// With [builder] it needs no [context]. Otherwise [context] can be any
  /// below the app's navigator, or the one of the navigator's own key.
  ///
  /// With [visible] false, a button that already shows stays.
  void attach({BuildContext? context, bool visible = true}) {
    if (visible) {
      button.show(context);
    } else {
      button.hideByDefault();
    }
  }

  /// Whether the floating button is currently shown
  bool get isOverlayAttached => button.isVisible.value;

  /// Removes the floating button if it's currently shown
  void detachOverlay() => button.hide();

  /// The console's page in an app without [builder].
  Route<void>? _page;

  /// Opens the console, unless it is open already. Completes when it closes.
  ///
  /// With [builder] it needs no [context].
  Future<void> openConsole([BuildContext? context]) async {
    if (!enabled) return;
    final host = button.currentHost;
    if (host != null) return host.open();

    assert(
      context != null,
      'Add `builder: netra.builder` to your MaterialApp, '
      'or pass a context to openConsole.',
    );
    if (context == null || (_page?.isActive ?? false)) return;
    final page = MaterialPageRoute<void>(
      builder: (_) => NetraAuthScreen(this),
      settings: const RouteSettings(name: '/netra_auth'),
    );
    _page = page;
    return Navigator.of(context, rootNavigator: true).push<void>(page);
  }

  /// Closes the console and every page in it.
  void closeConsole() {
    button.currentHost?.close();
    final page = _page;
    if (page == null || !page.isActive) return;
    page.navigator!
      ..popUntil((route) => identical(route, page) || route.isFirst)
      ..pop();
  }

  final _inspectors = <String, NetraInspector>{};

  /// The values registered with [inspect].
  List<NetraInspector> get inspectors => List.unmodifiable(_inspectors.values);

  /// Lets the console show the current value of [name], such as the signed-in
  /// user. [read] is called only when someone opens it there. Maps and lists
  /// are shown as a tree, so pass `toJson()` for your own classes.
  ///
  /// Using a [name] again replaces its earlier reader. The returned function
  /// removes this one, and does nothing if it was replaced.
  ///
  /// [read] and everything it uses stay in memory until it is removed, so a
  /// page must remove its own in `dispose`.
  VoidCallback inspect(String name, FutureOr<Object?> Function() read) {
    if (!enabled) return () {};
    final inspector = NetraInspector(name, read);
    _inspectors[name] = inspector;
    return () {
      if (identical(_inspectors[name], inspector)) _inspectors.remove(name);
    };
  }

  /// Removes all entries.
  void clear() {
    logs.clear();
    button.clearProblems();
  }
}
