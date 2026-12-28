import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netra/netra.dart';

class _FakeAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options, _, __) async =>
      ResponseBody.fromString(
        '{"ok":true}',
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

void main() {
  Netra build() => Netra(disableDebugConsoleLogs: true);

  test('log and database add entries, newest first', () {
    final netra = build();
    netra.log('hello');
    netra.database(target: 'language', value: 'en', source: 'prefs');

    expect(netra.logs.value.first, isA<DatabaseNetraEntry>());
    expect(netra.logs.value.last, isA<PlainNetraEntry>());

    netra.clear();
    expect(netra.logs.value, isEmpty);
  });

  test('the Dio interceptor records a request', () async {
    final netra = build();
    final dio = Dio()
      ..httpClientAdapter = _FakeAdapter()
      ..interceptors.add(NetraDioInterceptor(netra));

    await dio.get<dynamic>('https://example.com/items');

    final entry = netra.logs.value.whereType<NetworkNetraEntry>().single;
    expect(entry.request.url, 'https://example.com/items');
    expect(entry.response.statusCode, 200);
  });

  test('the old names are aliases of the new ones', () {
    // ignore: deprecated_member_use_from_same_package
    expect(Logarte, Netra);
  });

  testWidgets('the console opens and does not log its own routes', (
    tester,
  ) async {
    final netra = build();
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [NetraNavigatorObserver(netra)],
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    netra.clear();
    netra.log('visible entry');

    netra.openConsole(context);
    await tester.pumpAndSettle();

    expect(find.byType(NetraDashboardScreen), findsOneWidget);
    expect(find.textContaining('visible entry'), findsWidgets);
    expect(netra.logs.value.whereType<NavigatorNetraEntry>(), isEmpty);
  });
}
