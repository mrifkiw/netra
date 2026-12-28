import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:netra/netra.dart';

extension NetraNetworkEntryXs on NetworkNetraEntry {
  bool get hasDuration => request.sentAt != null && response.receivedAt != null;

  String get asReadableDuration {
    if (!hasDuration) {
      return 'N/A ms';
    }

    return '${response.receivedAt!.difference(request.sentAt!).inMilliseconds} ms';
  }

  /// The response size, or null when it is not known.
  String? get asReadableSize => response.size == null
      ? null
      : '${(response.size! / 1024).toStringAsFixed(2)} kb';

  String toCurlCommand() {
    final components = <String>['curl'];

    if (request.method.toUpperCase() != 'GET') {
      components.add("-X ${request.method.toUpperCase()}");
    }

    if (request.headers != null) {
      final headers = request.headers ?? {};
      headers.forEach((key, value) {
        components.add("-H '${_escape(key)}: ${_escape(value.toString())}'");
      });
    }

    if (request.body != null) {
      var body = request.body;

      // FormData can't be JSON-serialized, so keep only their fields attributes
      if (body is FormData) {
        body = Map.fromEntries(body.fields);
      }

      final bodyString = body is String ? body : _encode(body);
      components.add("-d '${_escape(bodyString)}'");
    }

    components.add("'${request.url}'");

    return components.join(' ');
  }

  String _encode(Object? body) {
    try {
      return jsonEncode(body);
    } catch (_) {
      return '$body';
    }
  }

  String _escape(String input) {
    return input.replaceAll("'", r"'\''");
  }
}
