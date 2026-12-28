import 'package:flutter/widgets.dart';
import 'package:netra/src/extensions/entry_extensions.dart';
import 'package:netra/src/extensions/object_extensions.dart';
import 'package:netra/src/extensions/route_extensions.dart';
import 'package:netra/src/extensions/string_extensions.dart';
import 'package:netra/src/models/netra_type.dart';
import 'package:netra/src/models/navigation_action.dart';

abstract class NetraEntry {
  final NetraType type;
  final DateTime _date;

  NetraEntry(this.type) : _date = DateTime.now();

  DateTime get date => _date;
  String get timeFormatted =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second}';

  List<String> get contents;
}

class PlainNetraEntry extends NetraEntry {
  final String message;
  final String? source;

  PlainNetraEntry(
    this.message, {
    this.source,
  }) : super(NetraType.plain);

  @override
  List<String> get contents => [
        message,
        if (source != null) source!,
      ];

  @override
  String toString() {
    return '[LOG]${source != null ? ' $source' : ''}\n$message';
  }
}

class NavigatorNetraEntry extends NetraEntry {
  final Route<dynamic>? route;
  final Route<dynamic>? previousRoute;
  final NavigationAction action;

  NavigatorNetraEntry({
    required this.route,
    required this.previousRoute,
    required this.action,
  }) : super(NetraType.navigation);

  @override
  List<String> get contents => [
        if (route?.settings.name != null) route!.settings.name!,
        if (route?.settings.arguments != null)
          route!.settings.arguments.toString(),
        action.name,
        if (previousRoute != null && previousRoute!.settings.name != null)
          previousRoute!.settings.name!,
        if (previousRoute != null && previousRoute!.settings.arguments != null)
          previousRoute!.settings.arguments.toString(),
      ];

  @override
  String toString() {
    final routeName = route?.routeName ?? 'unknown';
    final previousRouteName = previousRoute?.routeName;

    String actionText;
    if (previousRoute != null && action == NavigationAction.pop) {
      actionText = '$action from "$routeName" to "$previousRouteName"';
    } else {
      actionText = '$action to "$routeName"';
    }

    final buffer = StringBuffer('[NAVIGATION]\n$actionText');

    if (route?.settings.arguments != null) {
      buffer.write('\nARGS: ${route!.settings.arguments}');
    }

    return buffer.toString();
  }
}

class DatabaseNetraEntry extends NetraEntry {
  final String target;
  final Object? value;
  final String source;

  DatabaseNetraEntry({
    required this.target,
    required this.value,
    required this.source,
  }) : super(NetraType.database);

  @override
  List<String> get contents => [
        target,
        if (value != null) value.toString(),
        source,
      ];

  @override
  String toString() {
    return '[DATABASE] $source\nTARGET: $target\nVALUE: ${value?.toString() ?? 'null'}';
  }
}

class NetworkNetraEntry extends NetraEntry {
  final NetworkRequestNetraEntry request;
  final NetworkResponseNetraEntry response;

  NetworkNetraEntry({
    required this.request,
    required this.response,
  }) : super(NetraType.network);

  @override
  List<String> get contents => [
        request.url,
        request.method,
        if (request.headers != null) request.headers!.toString(),
        if (request.body != null) request.body.toString(),
        if (request.sentAt != null) request.sentAt.toString(),
        if (response.statusCode != null) response.statusCode.toString(),
        if (response.headers != null) response.headers!.toString(),
        if (response.body != null) response.body.toString(),
        if (response.receivedAt != null) response.receivedAt.toString(),
      ];

  @override
  String toString() {
    final duration = asReadableDuration;
    final size = response.body?.toString().asReadableSize ?? '0B';
    final statusText = response.statusCode != null
        ? '${response.statusCode} ${_getStatusText(response.statusCode!)}'
        : 'No Response';

    return '''[NETWORK] ${request.method} ${request.url}
STATUS: $statusText • $duration • $size
HEADERS: ${request.headers.prettyJson}
BODY: ${request.body.prettyJson}
RESPONSE: ${response.body.prettyJson}''';
  }

  String _getStatusText(int code) {
    if (code >= 200 && code < 300) return 'OK';
    if (code >= 400 && code < 500) return 'Client Error';
    if (code >= 500) return 'Server Error';
    return 'Unknown';
  }
}

class NetworkRequestNetraEntry {
  final String url;
  final String method;
  final Map<String, dynamic>? headers;
  final Object? body;
  final DateTime? sentAt;

  const NetworkRequestNetraEntry({
    required this.url,
    required this.method,
    required this.headers,
    this.body,
    this.sentAt,
  });
}

class NetworkResponseNetraEntry {
  final int? statusCode;
  final Map<String, String>? headers;
  final Object? body;
  final DateTime? receivedAt;

  NetworkResponseNetraEntry({
    required this.statusCode,
    required this.headers,
    required this.body,
    this.receivedAt,
  });
}
