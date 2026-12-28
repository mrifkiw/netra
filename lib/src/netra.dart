import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_auth_screen.dart';
import 'package:netra/src/console/netra_button_controller.dart';
import 'package:netra/src/extensions/object_extensions.dart';
import 'package:netra/src/extensions/route_extensions.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/navigation_action.dart';

class Netra {
  final String? password;
  final bool ignorePassword;
  final Function(String data)? onShare;
  final Function(String data)? onExport;
  final int logBufferLength;
  final Function(BuildContext context)? onRocketLongPressed;
  final Function(BuildContext context)? onRocketDoubleTapped;
  final bool disableDebugConsoleLogs;
  final Widget? customTab;

  Netra({
    this.password,
    this.ignorePassword = !kReleaseMode,
    this.onShare,
    this.onExport,
    this.onRocketLongPressed,
    this.onRocketDoubleTapped,
    this.logBufferLength = 2500,
    this.disableDebugConsoleLogs = false,
    this.customTab,
  });

  /// Controls the floating button that opens the console.
  late final NetraButtonController button = NetraButtonController(this);

  final logs = ValueNotifier(<NetraEntry>[]);
  void _add(NetraEntry entry) {
    if (logs.value.length > logBufferLength) {
      logs.value.removeAt(0);
    }
    logs.value = [entry, ...logs.value];
  }

  @Deprecated('Use netra.log() instead')
  void info(
    Object? message, {
    bool write = true,
    String? source,
  }) {
    _log(
      message,
      write: write,
      source: source,
    );
  }

  void log(
    Object? message, {
    bool write = true,
    StackTrace? stackTrace,
    String? source,
  }) {
    _log(
      message,
      write: write,
      stackTrace: stackTrace,
      source: source,
    );
  }

  @Deprecated('Use netra.log() instead')
  void error(
    Object? message, {
    StackTrace? stackTrace,
    bool write = true,
  }) {
    _log(
      'ERROR: $message\n\nTRACE: $stackTrace',
      write: write,
    );
  }

  void network({
    required NetworkRequestNetraEntry request,
    required NetworkResponseNetraEntry response,
    bool write = true,
  }) {
    try {
      _log(
        '[${request.method}] URL: ${request.url}',
        write: write,
      );
      _log(
        'HEADERS: ${request.headers.prettyJson}',
        write: write,
      );
      _log(
        'BODY: ${request.body.prettyJson}',
        write: write,
      );
      _log(
        'STATUS CODE: ${response.statusCode}',
        write: write,
      );
      _log(
        'RESPONSE HEADERS: ${response.headers.prettyJson}',
        write: write,
      );
      _log(
        'RESPONSE BODY: ${response.body.prettyJson}',
        write: write,
      );

      _add(
        NetworkNetraEntry(
          request: request,
          response: response,
        ),
      );
    } catch (_) {}
  }

  void _log(
    Object? message, {
    bool write = true,
    String? source,
    StackTrace? stackTrace,
  }) {
    if (!disableDebugConsoleLogs) {
      developer.log(
        message.toString(),
        name: 'netra',
        stackTrace: stackTrace,
      );
    }

    if (write) {
      _add(
        PlainNetraEntry(
          '${message.toString()}${stackTrace != null ? '\n\n$stackTrace' : ''}',
          source: source,
        ),
      );
    }
  }

  void navigation({
    required Route<dynamic>? route,
    required Route<dynamic>? previousRoute,
    required NavigationAction action,
  }) {
    try {
      if ([route.routeName, previousRoute.routeName]
          .any((e) => e?.contains('/netra') == true)) {
        return;
      }

      // TODO: make it common logic
      final message = previousRoute != null
          ? action == NavigationAction.pop
              ? '$action from "${route.routeName}" to "${previousRoute.routeName}"'
              : '$action to "${route.routeName}"'
          : '$action to "${route.routeName}"';

      _log(message, write: false);

      _add(
        NavigatorNetraEntry(
          route: route,
          previousRoute: previousRoute,
          action: action,
        ),
      );
    } catch (_) {}
  }

  void database({
    required String target,
    required Object? value,
    required String source,
  }) {
    try {
      _log(
        '$source: $target → $value',
        write: false,
      );

      _add(
        DatabaseNetraEntry(
          target: target,
          value: value,
          source: source,
        ),
      );
    } catch (_) {}
  }

  void attach({
    required BuildContext context,
    required bool visible,
  }) {
    if (visible) button.show(context);
  }

  /// Whether the floating button is currently shown
  bool get isOverlayAttached => button.isVisible.value;

  /// Removes the floating button if it's currently shown
  void detachOverlay() => button.hide();

  Future<void> openConsole(BuildContext context) async {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NetraAuthScreen(this),
        settings: const RouteSettings(name: '/netra_auth'),
      ),
    );
  }

  void clear() {
    logs.value = [];
  }
}
