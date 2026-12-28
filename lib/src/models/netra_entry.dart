import 'package:netra/src/extensions/entry_extensions.dart';
import 'package:netra/src/extensions/object_extensions.dart';
import 'package:netra/src/models/netra_network_capture.dart';
import 'package:netra/src/models/netra_type.dart';
import 'package:netra/src/models/navigation_action.dart';
import 'package:netra/src/models/netra_level.dart';

abstract class NetraEntry {
  final NetraType type;
  final DateTime _date;

  NetraEntry(this.type) : _date = DateTime.now();

  DateTime get date => _date;
  String get timeFormatted =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}';

  List<String> get contents;

  /// Whether it belongs under "Problems": a failed request, a warning or an
  /// error.
  bool get isProblem => false;

  /// [contents] ready for a search, prepared the first time it is needed.
  late final String searchText = contents.join('\n').toLowerCase();
}

class PlainNetraEntry extends NetraEntry {
  final String message;
  final String? source;
  final NetraLevel level;
  final String? stackTrace;

  PlainNetraEntry(
    this.message, {
    this.source,
    this.level = NetraLevel.info,
    this.stackTrace,
  }) : super(NetraType.plain);

  @override
  bool get isProblem => level.index >= NetraLevel.warning.index;

  @override
  List<String> get contents => [
        message,
        if (source != null) source!,
        level.name,
        if (stackTrace != null) stackTrace!,
      ];

  @override
  String toString() {
    return '[${level.name.toUpperCase()}]${source != null ? ' $source' : ''}\n'
        '$message${stackTrace == null ? '' : '\n\n$stackTrace'}';
  }
}

class NavigatorNetraEntry extends NetraEntry {
  /// Names only: keeping the route itself would keep its closed page in
  /// memory.
  final String routeName;
  final String? previousRouteName;
  final NavigationAction action;

  /// The route's arguments as they were logged, with secrets hidden.
  final Object? arguments;

  NavigatorNetraEntry({
    required this.routeName,
    required this.previousRouteName,
    required this.action,
    this.arguments,
  }) : super(NetraType.navigation);

  /// Such as `PUSH to "/home"`.
  String get message => previousRouteName != null &&
          action == NavigationAction.pop
      ? '$action from "$routeName" to "$previousRouteName"'
      : '$action to "$routeName"';

  @override
  List<String> get contents => [
        routeName,
        if (previousRouteName != null) previousRouteName!,
        action.name,
        if (arguments != null) arguments.toString(),
      ];

  @override
  String toString() =>
      '[NAVIGATION]\n$message${arguments == null ? '' : '\nARGS: $arguments'}';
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

  /// How much of the request was kept.
  final NetraNetworkCapture capture;

  NetworkNetraEntry({
    required this.request,
    required this.response,
    this.capture = NetraNetworkCapture.full,
  }) : super(NetraType.network);

  /// The app cancelling its own request is not a problem.
  @override
  bool get isProblem =>
      (response.error != null && response.error != 'cancel') ||
      (response.statusCode ?? 0) >= 400;

  bool get isSuccess {
    final code = response.statusCode;
    return code != null && code >= 200 && code < 400 && response.error == null;
  }

  @override
  List<String> get contents => [
        request.url,
        request.method,
        if (request.headers != null) request.headers!.toString(),
        if (request.body != null) request.body.toString(),
        if (request.sentAt != null) request.sentAt.toString(),
        if (response.statusCode != null) response.statusCode.toString(),
        if (response.error != null) response.error!,
        if (response.headers != null) response.headers!.toString(),
        if (response.body != null) response.body.toString(),
        if (response.receivedAt != null) response.receivedAt.toString(),
      ];

  @override
  String toString() {
    final summary = '[NETWORK] ${request.method} ${request.url}\n'
        'STATUS: $statusLabel • $asReadableDuration'
        '${asReadableSize == null ? '' : ' • $asReadableSize'}';
    if (capture == NetraNetworkCapture.summary) return summary;

    return '''$summary
HEADERS: ${request.headers.prettyJson}
BODY: ${request.body.prettyJson}
RESPONSE: ${response.body.prettyJson}''';
  }

  /// Such as `200 OK`, or the reason when there was no response.
  String get statusLabel {
    final code = response.statusCode;
    if (code == null) return response.error ?? 'No Response';
    return '$code ${_getStatusText(code)}';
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

  /// Why there is no usable response, such as `connectionTimeout`.
  final String? error;

  /// Size of the body in bytes, when known.
  final int? size;

  NetworkResponseNetraEntry({
    required this.statusCode,
    required this.headers,
    required this.body,
    this.receivedAt,
    this.error,
    this.size,
  });
}
