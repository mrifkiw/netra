import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netra/netra.dart';
import 'package:netra/src/extensions/entry_extensions.dart';

const _secret = 'S3CRET';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter({this.fails = false});

  final bool fails;

  @override
  Future<ResponseBody> fetch(RequestOptions options, _, __) async {
    if (fails) {
      throw DioException.connectionTimeout(
        timeout: Duration.zero,
        requestOptions: options,
      );
    }
    return ResponseBody.fromString('{"token":"$_secret"}', 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      Headers.contentLengthHeader: ['2048'],
      'set-cookie': ['id=$_secret'],
    });
  }

  @override
  void close({bool force = false}) {}
}

/// Counts how often it is turned into text.
class _Counted {
  int reads = 0;

  @override
  String toString() {
    reads++;
    return 'counted';
  }
}

void main() {
  Netra build({
    NetraNetworkCapture capture = NetraNetworkCapture.summary,
    int length = 2500,
    bool enabled = true,
    String? password,
    Widget? customTab,
  }) =>
      Netra(
        enabled: enabled,
        password: password,
        ignorePassword: false,
        logBufferLength: length,
        networkCapture: capture,
        customTab: customTab,
        onShare: (_) {},
        disableDebugConsoleLogs: true,
      );

  Future<NetworkNetraEntry> send(Netra netra, {bool fails = false}) async {
    final dio = Dio()
      ..httpClientAdapter = _FakeAdapter(fails: fails)
      ..interceptors.add(NetraDioInterceptor(netra));
    try {
      await dio.post<dynamic>(
        'https://example.com/items?access_token=$_secret',
        data: {'password': _secret, 'name': 'A'},
        options: Options(headers: {'Authorization': 'Basic $_secret'}),
      );
    } on DioException catch (_) {}
    return netra.logs.value.whereType<NetworkNetraEntry>().single;
  }

  Future<BuildContext> pumpApp(WidgetTester tester, {Netra? observed}) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [
        if (observed != null) NetraNavigatorObserver(observed),
      ],
      home: Builder(builder: (c) {
        context = c;
        return const Text('app page');
      }),
    ));
    return context;
  }

  group('storage', () {
    test('entries are newest first and clear removes them', () {
      final netra = build()
        ..log('hello')
        ..database(target: 'language', value: 'en', source: 'prefs');
      expect(netra.logs.value.first, isA<DatabaseNetraEntry>());
      expect(netra.logs.value.last, isA<PlainNetraEntry>());

      netra.clear();
      expect(netra.logs.value, isEmpty);
      expect(netra.logs.count(NetraType.plain), 0);
    });

    test('a full log drops the oldest entry', () {
      final netra = build(length: 3);
      netra.database(target: 'a', value: 1, source: 'b');
      for (var i = 0; i < 4; i++) {
        netra.log('$i');
      }
      expect(netra.logs.value.map((e) => e.contents.first), ['3', '2', '1']);
      expect(netra.logs.count(NetraType.plain), 3);
      expect(netra.logs.count(NetraType.database), 0);
    });

    test('stores nothing when it is off', () {
      final value = _Counted();
      final netra = build(enabled: false)
        ..log(value)
        ..database(target: 'a', value: value, source: 'b');
      expect(netra.logs.value, isEmpty);
      expect(value.reads, 0);
    });

    testWidgets('logging while building is safe and heard once per frame',
        (tester) async {
      final netra = build();
      var calls = 0;
      netra.logs.addListener(() => calls++);
      await tester.pumpWidget(ListenableBuilder(
        listenable: netra.logs,
        builder: (_, __) => Builder(builder: (_) {
          if (netra.logs.length < 5) {
            for (var i = 0; i < 5; i++) {
              netra.log('during build');
            }
          }
          return const SizedBox();
        }),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(calls, 1);
    });
  });

  group('network', () {
    test('summary keeps no query, headers or bodies', () async {
      final entry = await send(build());
      expect(entry.request.url, 'https://example.com/items');
      expect(entry.response.statusCode, 200);
      expect(entry.request.headers, isNull);
      expect(entry.request.body, isNull);
      expect(entry.response.headers, isNull);
      expect(entry.response.body, isNull);
      expect(entry.asReadableSize, '2.00 kb');
      expect('$entry', contains('200 OK'));
    });

    test('full hides secrets in the entry, its text and its cURL', () async {
      final entry = await send(build(capture: NetraNetworkCapture.full));
      expect(entry.request.body, {'password': '[redacted]', 'name': 'A'});
      expect('$entry', isNot(contains(_secret)));
      expect(entry.toCurlCommand(), isNot(contains(_secret)));
      expect(entry.searchText, isNot(contains(_secret.toLowerCase())));
    });

    test('a failed request shows its reason and duration', () async {
      final entry = await send(build(), fails: true);
      expect(entry.response.statusCode, isNull);
      expect(entry.statusLabel, 'connectionTimeout');
      expect(entry.asReadableDuration, isNot('N/A ms'));
    });
  });

  test('a storage value under a sensitive key is hidden', () {
    final netra = build()
      ..database(target: 'access_token', value: _secret, source: 'prefs')
      ..log('password=$_secret');
    expect(netra.logs.value.join(), isNot(contains(_secret)));
  });

  test('times have two digits', () {
    final netra = build()..log('a');
    expect(netra.logs.value.single.timeFormatted,
        matches(RegExp(r'^\d\d:\d\d:\d\d$')));
  });

  test('the old names are aliases of the new ones', () {
    // ignore: deprecated_member_use_from_same_package
    expect(Logarte, Netra);
  });

  testWidgets('navigation keeps names and hides sensitive arguments',
      (tester) async {
    final netra = build();
    final context = await pumpApp(tester, observed: netra);
    netra.clear();
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => const SizedBox(),
      settings: const RouteSettings(
        name: '/details',
        arguments: {'token': _secret, 'id': 3},
      ),
    ));
    await tester.pumpAndSettle();
    final entry = netra.logs.value.single as NavigatorNetraEntry;
    expect(entry.message, 'PUSH to "/details"');
    expect(entry.arguments, {'token': '[redacted]', 'id': 3});
  });

  group('console', () {
    testWidgets('opens and does not log its own routes', (tester) async {
      final netra = build();
      final context = await pumpApp(tester, observed: netra);
      netra
        ..clear()
        ..log('visible *entry*');

      netra.openConsole(context);
      await tester.pumpAndSettle();

      expect(find.text('visible *entry*'), findsOneWidget);
      expect(netra.logs.count(NetraType.navigation), 0);
    });

    testWidgets('does not open when Netra is off', (tester) async {
      final context = await pumpApp(tester);
      build(enabled: false).openConsole(context);
      await tester.pumpAndSettle();
      expect(find.text('app page'), findsOneWidget);
    });

    testWidgets('password: back leaves, wrong stays, right opens, lock asks',
        (tester) async {
      final netra = build(password: 'right');
      final context = await pumpApp(tester);

      netra.openConsole(context);
      await tester.pumpAndSettle();
      expect(find.byType(NetraDashboardScreen), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('app page'), findsOneWidget);

      netra.openConsole(context);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'wrong');
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.byType(NetraDashboardScreen), findsNothing);
      expect(find.text('Wrong password. Try again.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'right');
      await tester.tap(find.text('Unlock'));
      await tester.pumpAndSettle();
      expect(find.byType(NetraDashboardScreen), findsOneWidget);

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lock console'));
      await tester.pumpAndSettle();
      expect(find.text('app page'), findsOneWidget);
      expect(netra.isLocked, isTrue);
    });

    testWidgets('search finds entries and new ones arrive while open',
        (tester) async {
      final netra = build()
        ..log('apple')
        ..log('banana');
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.enterText(find.byType(TextField), 'APP');
      await tester.pumpAndSettle();
      expect(find.text('apple'), findsOneWidget);
      expect(find.text('banana'), findsNothing);

      netra.log('pineapple');
      await tester.pump();
      await tester.pump();
      expect(find.text('pineapple'), findsOneWidget);
    });

    testWidgets('the list stays still while reading further down',
        (tester) async {
      final netra = build();
      for (var i = 0; i < 100; i++) {
        netra.log('entry $i');
      }
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();
      final visible = find.textContaining('entry ').at(6);
      final text = tester.widget<Text>(visible).data!;
      final before = tester.getTopLeft(visible);

      netra
        ..log('new a')
        ..log('new b');
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text(text)), before);

      await tester.tap(find.text('2 new entries'));
      await tester.pumpAndSettle();
      expect(find.text('new b'), findsOneWidget);
      expect(find.text('2 new entries'), findsNothing);
    });

    testWidgets('filters show their own entries and problems', (tester) async {
      final netra = build()
        ..log('plain')
        ..log('careful', level: NetraLevel.warning)
        ..log('broken', stackTrace: StackTrace.current)
        ..database(target: 'language', value: 'en', source: 'prefs');
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));

      await tester.tap(find.text('Problems 2'));
      await tester.pumpAndSettle();
      expect(find.text('careful'), findsOneWidget);
      expect(find.text('broken'), findsOneWidget);
      expect(find.text('plain'), findsNothing);

      await tester.tap(find.text('Network'));
      await tester.pumpAndSettle();
      expect(find.text('No requests yet'), findsOneWidget);
    });

    testWidgets('clearing can be undone, before entries that came since',
        (tester) async {
      final netra = build()
        ..log('first')
        ..log('second', level: NetraLevel.error);
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing logged yet'), findsOneWidget);
      expect(netra.logs.problems, 0);

      netra.log('third');
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(netra.logs.value.map((e) => e.contents.first),
          ['third', 'second', 'first']);
      expect(netra.logs.problems, 1);
    });

    testWidgets('request details open in both capture modes', (tester) async {
      for (final capture in NetraNetworkCapture.values) {
        final netra = build(capture: capture);
        await tester.runAsync(() => send(netra));
        await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          home: NetraDashboardScreen(netra),
        ));
        await tester.tap(find.text('POST'));
        await tester.pumpAndSettle();
        final full = capture == NetraNetworkCapture.full;
        expect(find.text('200 OK'), findsOneWidget);
        expect(find.text('Body'), full ? findsOneWidget : findsNothing);
        expect(find.textContaining('are not kept'),
            full ? findsNothing : findsOneWidget);
        if (full) {
          expect(find.textContaining('"token"'), findsOneWidget);
          await tester.tap(find.text('Request'));
          await tester.pumpAndSettle();
          expect(find.textContaining('"name": "A"'), findsOneWidget);
        }
        expect(find.textContaining(_secret), findsNothing);
      }
    });

    testWidgets('a large body is laid out in parts and copied whole',
        (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      final text = [
        for (var i = 0; i < 3000; i++) 'line $i',
        'x' * 5000,
      ].join('\n');
      final netra = build()..log(text);
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.tap(find.textContaining('line 0'));
      await tester.pumpAndSettle();
      expect(find.textContaining('line 0\n'), findsOneWidget);
      expect(find.textContaining('line 2900\n'), findsNothing);
      await tester.tap(find.byTooltip('Copy: Message'));
      await tester.pump();
      expect(copied, text);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('fits light, dark, large text, small screens and no Material',
        (tester) async {
      final view = tester.view..devicePixelRatio = 1;
      addTearDown(view.reset);
      Widget app(Netra netra, ThemeData theme, double scale) => MaterialApp(
            key: UniqueKey(),
            theme: theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: NetraDashboardScreen(netra),
          );
      // Many apps give buttons an endless width.
      final wide = ThemeData(
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(double.infinity, 56),
          ),
        ),
      );
      for (final theme in [ThemeData.light(), ThemeData.dark(), wide]) {
        for (final size in const [Size(320, 568), Size(700, 330)]) {
          for (final scale in [1.0, 2.0]) {
            view.physicalSize = size;
            final netra = Netra(
              disableDebugConsoleLogs: true,
              networkCapture: NetraNetworkCapture.full,
              onExport: (_) {},
              onShare: (_) {},
              tools: [
                NetraTool(
                  label: 'Server',
                  icon: Icons.dns_outlined,
                  builder: (_) => const Text('my tool'),
                ),
              ],
            )
              ..log('A long message ' * 30, source: 'Somewhere')
              ..database(target: 'language', value: 'en', source: 'prefs');
            await tester.runAsync(() => send(netra));
            await tester.pumpWidget(app(netra, theme, scale));
            await tester.pumpAndSettle();
            await tester.tap(find.text('POST'));
            await tester.pumpAndSettle();
            await tester.tap(find.byType(BackButton));
            await tester.pumpAndSettle();
            await tester.tap(find.byIcon(Icons.handyman_outlined));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Server'));
            await tester.pumpAndSettle();
            expect(find.text('my tool'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
      }

      final netra = build()..log('hello');
      await tester.pumpWidget(CupertinoApp(home: NetraDashboardScreen(netra)));
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      expect(find.text('Clear all'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('texts and theme can be replaced', (tester) async {
      final netra = Netra(
        disableDebugConsoleLogs: true,
        strings: const NetraStrings(title: 'Konsol', all: 'Semua'),
        theme: (_) => ThemeData(scaffoldBackgroundColor: Colors.pink),
      );
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      expect(find.text('Konsol'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);
      final context = tester.element(find.text('Konsol'));
      expect(Theme.of(context).scaffoldBackgroundColor, Colors.pink);
    });

    testWidgets('its menus are not logged as pages', (tester) async {
      final netra = build(customTab: const Text('old tab'));
      final context = await pumpApp(tester, observed: netra);
      netra.clear();
      netra.openConsole(context);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      expect(find.text('old tab'), findsOneWidget);
      expect(netra.logs.value, isEmpty);
    });

    testWidgets('ten taps show the button, and again after hiding it',
        (tester) async {
      final netra = build();
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: NetraMagicalTap(netra: netra, child: const Text('tap')),
        ),
      ));
      for (var round = 0; round < 2; round++) {
        for (var i = 0; i < 10; i++) {
          await tester.tap(find.text('tap'));
        }
        await tester.pumpAndSettle();
        expect(netra.isOverlayAttached, isTrue);
        netra.detachOverlay();
        await tester.pumpAndSettle();
        expect(netra.isOverlayAttached, isFalse);
      }
    });

    testWidgets('a hidden button stays hidden until asked for', (tester) async {
      final netra = build();
      final context = await pumpApp(tester);
      netra.attach(context: context, visible: true);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Open console'), findsOneWidget);

      netra.openConsole(context);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hide floating button'));
      await tester.pumpAndSettle();
      expect(netra.button.isHidden.value, isTrue);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      netra.attach(context: context, visible: true);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Open console'), findsNothing);

      netra.button.isHidden.value = false;
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Open console'), findsOneWidget);
    });

    testWidgets('the button shows from a navigator key, moves and opens',
        (tester) async {
      final netra = build();
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(navigatorKey: key, home: const Text('app page')),
      );
      netra.attach(context: key.currentContext!, visible: true);
      await tester.pumpAndSettle();

      final button = find.byIcon(Icons.terminal_rounded);
      await tester.drag(button, const Offset(-600, -100));
      await tester.pumpAndSettle();
      expect(tester.getCenter(button).dx, lessThan(100));

      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(NetraDashboardScreen), findsOneWidget);
    });

    testWidgets('an app without the button opens the console with ten taps',
        (tester) async {
      final netra = Netra(floatingButton: false, disableDebugConsoleLogs: true);
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: NetraMagicalTap(netra: netra, child: const Text('tap')),
        ),
      ));
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.text('tap'));
      }
      await tester.pumpAndSettle();
      expect(netra.isOverlayAttached, isFalse);
      expect(find.byType(NetraDashboardScreen), findsOneWidget);
    });
  });
}
