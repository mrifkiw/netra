import 'package:dio/dio.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_network_capture.dart';
import 'package:netra/src/netra.dart';

class NetraDioInterceptor extends Interceptor {
  final Netra _netra;

  NetraDioInterceptor(this._netra);

  /// An [Expando] forgets a request once nothing else uses it.
  final _sentAt = Expando<DateTime>();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    _sentAt[options] = DateTime.now();
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _record(response.requestOptions, response);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _record(err.requestOptions, err.response, error: err.type.name);
    handler.next(err);
  }

  void _record(RequestOptions options, Response? response, {String? error}) {
    if (!_netra.enabled) return;
    // Logging must never break a request.
    try {
      final full = _netra.networkCapture == NetraNetworkCapture.full;
      _netra.network(
        request: NetworkRequestNetraEntry(
          url: options.uri.toString(),
          method: options.method,
          headers: full ? options.headers : null,
          body: full ? options.data : null,
          sentAt: _sentAt[options],
        ),
        response: NetworkResponseNetraEntry(
          statusCode: response?.statusCode,
          headers: full
              ? response?.headers.map.map(
                  (key, value) => MapEntry(key, value.join(', ')),
                )
              : null,
          body: full ? response?.data : null,
          receivedAt: DateTime.now(),
          error: error,
          size: int.tryParse(
            response?.headers.value(Headers.contentLengthHeader) ?? '',
          ),
        ),
      );
    } catch (_) {}
  }
}
