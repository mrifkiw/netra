import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netra/netra.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_empty_state.dart';
import 'package:netra/src/console/netra_entry_details_screen.dart';
import 'package:netra/src/console/netra_gradients.dart';
import 'package:netra/src/console/netra_icon_seat.dart';
import 'package:netra/src/console/netra_theme.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/console/ui/netra_segments.dart';
import 'package:netra/src/console/ui/netra_shimmer.dart';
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

class _AppColors extends ThemeExtension<_AppColors> {
  const _AppColors(this.name);

  final String name;

  @override
  _AppColors copyWith() => this;

  @override
  _AppColors lerp(_AppColors? other, double t) => this;
}

/// The size of the window in every test: a phone, unless it sets another.
void _resize(Size size) =>
    TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!
      ..devicePixelRatio = 1
      ..physicalSize = size;

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    _resize(const Size(400, 800));
    addTearDown(TestWidgetsFlutterBinding
        .instance.platformDispatcher.implicitView!.reset);
  });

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

  Future<void> openLive(WidgetTester tester, String name) async {
    await tester.tap(find.byIcon(NetraIcons.tools));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Live values'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  /// The last copied text.
  String? Function() watchClipboard(WidgetTester tester) {
    String? copied;
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    return () => copied;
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

      await tester.ensureVisible(find.text('Network'));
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
          expect(find.text('token: "[redacted]"'), findsOneWidget);
          await tester.tap(find.text('Request'));
          await tester.pumpAndSettle();
          expect(find.text('name: "A"'), findsOneWidget);
          await tester.tap(find.text('View as text'));
          await tester.pumpAndSettle();
          expect(find.textContaining('"name": "A"'), findsOneWidget);
        }
        expect(find.textContaining(_secret), findsNothing);
      }
    });

    testWidgets('a large body is laid out in parts and copied whole',
        (tester) async {
      final copied = watchClipboard(tester);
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
      expect(copied(), text);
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
              theme: theme == wide ? Theme.of : null,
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
              ..inspect(
                'A value with quite a long name',
                () => {
                  'a long key ' * 5: {'nested': 'text ' * 100},
                },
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
            await tester.tap(find.byIcon(NetraIcons.tools));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Server'));
            await tester.pumpAndSettle();
            expect(find.text('my tool'), findsOneWidget);
            await tester.tap(find.byType(BackButton));
            await tester.pumpAndSettle();
            await openLive(tester, 'A value with quite a long name');
            await tester.tap(find.textContaining('a long key'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      }

      final netra = build()
        ..log('hello')
        ..inspect('user', () => {'id': 1});
      await tester.pumpWidget(CupertinoApp(home: NetraDashboardScreen(netra)));
      await openLive(tester, 'user');
      expect(find.text('id: 1'), findsOneWidget);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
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

    testWidgets('a menu opens at its button when the keyboard closes',
        (tester) async {
      _resize(const Size(1180, 820));
      final netra = build()..inspect('user', () => 1);
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      final rest = tester.getRect(find.text('Tools'));
      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Tools')).top, lessThan(rest.top));

      await tester.tap(find.text('Tools'));
      await tester.pump();
      expect(find.text('Live values'), findsNothing);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final menu = tester.getRect(find.text('Live values'));
      expect(tester.getRect(find.text('Tools')), rest);
      expect((menu.center.dy - rest.center.dy).abs(), lessThan(100));
    });

    testWidgets('has its own look, or the theme of the app', (tester) async {
      Future<ThemeData> open(ThemeData app, Netra netra) async {
        await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          theme: app,
          home: NetraDashboardScreen(netra),
        ));
        return Theme.of(tester.element(find.text('All')));
      }

      expect((await open(ThemeData.light(), build())).colorScheme,
          NetraTheme.light.colorScheme);
      expect((await open(ThemeData.dark(), build())).colorScheme,
          NetraTheme.dark.colorScheme);
      final app = ThemeData(primaryColor: Colors.pink);
      final shown = await open(
        app,
        Netra(theme: Theme.of, disableDebugConsoleLogs: true),
      );
      expect(shown.primaryColor, Colors.pink);
    });

    testWidgets('page titles start beside the back button on iOS too',
        (tester) async {
      final netra = Netra(
        disableDebugConsoleLogs: true,
        theme: (_) => NetraTheme.light.copyWith(platform: TargetPlatform.iOS),
      )..inspect('user', () => 1);
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Live values'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Live values')).dx, 72);
    });

    testWidgets('a sheet from the bar has visible icons', (tester) async {
      final netra = Netra(disableDebugConsoleLogs: true);
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      final close = find.descendant(
        of: find.byTooltip('Close'),
        matching: find.byType(RichText),
      );
      final colors = NetraTheme.light.colorScheme;
      expect(
        tester.widget<RichText>(close).text.style!.color,
        anyOf(colors.onSurface, colors.onSurfaceVariant),
      );
    });

    testWidgets("a tool keeps the app's theme", (tester) async {
      final netra = Netra(
        disableDebugConsoleLogs: true,
        tools: [
          NetraTool(
            label: 'Server',
            icon: Icons.dns_outlined,
            builder: (context) =>
                Text(Theme.of(context).extension<_AppColors>()!.name),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(extensions: const [_AppColors('mine')]),
        home: NetraDashboardScreen(netra),
      ));
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Server'));
      await tester.pumpAndSettle();
      expect(find.text('mine'), findsOneWidget);
      // Its background fills the page below the bar.
      final page = tester.getRect(find
          .ancestor(of: find.text('mine'), matching: find.byType(Material))
          .first);
      expect(page.size, const Size(400, 800 - 68));
    });

    test('every colour pair can be read', () {
      double contrast(Color a, Color b) {
        final (x, y) = (a.computeLuminance(), b.computeLuminance());
        return x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05);
      }

      for (final theme in [NetraTheme.light, NetraTheme.dark]) {
        final scheme = theme.colorScheme;
        final colors = theme.extension<NetraColors>()!;
        final pairs = [
          (scheme.onPrimary, scheme.primary),
          (scheme.onSecondaryContainer, scheme.secondaryContainer),
          (scheme.onTertiary, scheme.tertiary),
          (scheme.error, colors.errorSeat),
          (colors.success, colors.successSeat),
          (colors.warning, colors.warningSeat),
          for (final tone in [
            colors.network,
            colors.logs,
            colors.storage,
            colors.navigation,
            colors.live,
          ])
            (tone.icon, tone.seat),
          for (final ground in [scheme.surface, theme.cardColor])
            for (final text in [
              scheme.primary,
              scheme.onSurface,
              scheme.onSurfaceVariant,
              scheme.error,
              colors.success,
              colors.warning,
            ])
              (text, ground),
        ];
        for (final (a, b) in pairs) {
          expect(contrast(a, b), greaterThan(4.5), reason: '$a on $b');
        }
      }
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

      final button = find.byIcon(NetraIcons.terminal);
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

    testWidgets('each kind and level has its icon, and its tag as text',
        (tester) async {
      Future<void> check(Netra netra, String tag, NetraIcon icon) async {
        await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          home: NetraDashboardScreen(netra),
        ));
        expect(find.text(tag), findsOneWidget);
        expect(tester.widget<NetraIconSeat>(find.byType(NetraIconSeat)).icon,
            icon);
        final row = find.byType(NetraIconSeat);
        expect(tester.getSize(row), const Size.square(36));
        final tone = icon.toneOf(tester.element(row));
        expect(row, paints..circle(color: tone.seat, radius: 18));

        await tester.tap(find.text(tag));
        await tester.pumpAndSettle();
        final title = find.byType(NetraIconSeat);
        expect(tester.widget<NetraIconSeat>(title).icon, icon);
        expect(tester.getSize(title), const Size.square(44));
      }

      for (final (level, tag, icon) in [
        (NetraLevel.debug, 'DEBUG', NetraIcon.logs),
        (NetraLevel.info, 'LOG', NetraIcon.logs),
        (NetraLevel.warning, 'WARN', NetraIcon.warning),
        (NetraLevel.error, 'ERROR', NetraIcon.error),
      ]) {
        await check(build()..log('hello', level: level), tag, icon);
      }
      await check(build()..database(target: 'a', value: 1, source: 'b'), 'DB',
          NetraIcon.storage);

      final failed = build();
      await tester.runAsync(() => send(failed, fails: true));
      await check(failed, 'POST', NetraIcon.network);

      final moved = build();
      await pumpApp(tester, observed: moved);
      await check(moved, 'NAV', NetraIcon.navigation);
    });

    testWidgets('filter icons have the colour of their kind, or of the text',
        (tester) async {
      for (final custom in [null, ThemeData.light(), ThemeData.dark()]) {
        await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          home: NetraDashboardScreen(Netra(
            theme: custom == null ? null : (_) => custom,
            disableDebugConsoleLogs: true,
          )),
        ));
        final icon = find.byIcon(NetraIcon.network.data.lines);
        final context = tester.element(find.text('Network'));
        expect(tester.widget<Icon>(icon).color,
            NetraColors.of(context).network.icon);

        await tester.ensureVisible(find.text('Network'));
        await tester.tap(find.text('Network'));
        await tester.pumpAndSettle();
        final color = tester
            .widget<Icon>(find.descendant(
              of: find.byType(ChoiceChip),
              matching: icon,
            ))
            .color;
        final text = tester.renderObject<RenderParagraph>(find.text('Network'));
        expect(color, text.text.style!.color);
        if (custom == null) {
          expect(color, NetraTheme.light.colorScheme.onPrimary);
        }
      }
    });

    testWidgets('gradients come with the default theme only', (tester) async {
      Iterable<Gradient> painted() => tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .map((decoration) => decoration.gradient)
          .whereType<Gradient>();

      for (final custom in [null, ThemeData.light(), ThemeData.dark()]) {
        final matcher = custom == null ? isNotEmpty : isEmpty;
        final netra = Netra(
          theme: custom == null ? null : (_) => custom,
          password: 'right',
          ignorePassword: false,
          disableDebugConsoleLogs: true,
        );
        await tester.pumpWidget(const SizedBox());
        final context = await pumpApp(tester);
        netra.attach(context: context, visible: true);
        await tester.pumpAndSettle();
        expect(painted(), matcher, reason: 'the button');

        await tester.tap(find.bySemanticsLabel('Open console'));
        await tester.pumpAndSettle();
        expect(painted(), matcher, reason: 'the password page');

        await tester.enterText(find.byType(TextField), 'right');
        await tester.tap(find.text('Unlock'));
        await tester.pumpAndSettle();
        Iterable<Gradient> bar() => tester
            .widgetList<DecoratedBox>(find.descendant(
              of: find.byType(AppBar),
              matching: find.byType(DecoratedBox),
            ))
            .map((box) => (box.decoration as BoxDecoration).gradient)
            .whereType<Gradient>();
        expect(bar(), matcher);
        expect(painted().length, custom == null ? greaterThan(2) : 0);
        if (custom == null) {
          expect(
              tester.getSize(find.descendant(
                of: find.byType(AppBar),
                matching: find.byType(NetraGradientBox),
              )),
              tester.getSize(find.byType(AppBar)));
          for (final finder in [
            find.text('Console'),
            find.descendant(
              of: find.byTooltip('More'),
              matching: find.byType(RichText),
            ),
          ]) {
            expect(
                tester
                    .renderObject<RenderParagraph>(finder.last)
                    .text
                    .style!
                    .color,
                NetraGradient.samudra.foreground);
          }
        }

        netra.log('hello');
        await tester.pumpAndSettle();
        await tester.tap(find.text('hello'));
        await tester.pumpAndSettle();
        expect(bar(), isEmpty, reason: 'only the main list has it');
        netra.detachOverlay();
      }
    });

    testWidgets('empty states fit small screens and large text',
        (tester) async {
      final view = tester.view..devicePixelRatio = 1;
      addTearDown(view.reset);
      for (final theme in [ThemeData.light(), ThemeData.dark()]) {
        for (final custom in [false, true]) {
          for (final size in const [Size(320, 568), Size(700, 330)]) {
            for (final scale in [1.0, 2.0]) {
              view.physicalSize = size;
              await tester.pumpWidget(MaterialApp(
                key: UniqueKey(),
                theme: theme,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: NetraDashboardScreen(Netra(
                  theme: custom ? Theme.of : null,
                  disableDebugConsoleLogs: true,
                )),
              ));
              for (final (filter, title) in [
                ('All', 'Nothing logged yet'),
                ('Problems', 'No problems'),
                ('Network', 'No requests yet'),
                ('Navigation', 'No page changes yet'),
              ]) {
                await tester.ensureVisible(find.text(filter));
                await tester.tap(find.text(filter));
                await tester.pumpAndSettle();
                expect(find.text(title), findsOneWidget);
                expect(find.byType(NetraIconSeat),
                    filter == 'Problems' ? findsOneWidget : findsNothing);
              }
              await tester.enterText(find.byType(TextField), 'nothing ' * 9);
              await tester.pumpAndSettle();
              expect(find.text('No matches'), findsOneWidget);
              await tester.ensureVisible(find.text('Clear search'));
              await tester.tap(find.text('Clear search'));
              await tester.pumpAndSettle();
              expect(find.text('No page changes yet'), findsOneWidget);
              expect(find.byType(NetraEmptyState), findsOneWidget);
              expect(tester.takeException(), isNull);
            }
          }
        }
      }
    });

    test('text can be read on a moving gradient', () {
      for (final gradient in NetraGradient.values) {
        final text = gradient.foreground.computeLuminance();
        for (final color in netraDriftColors(gradient)) {
          final ground = color.computeLuminance();
          final contrast = text > ground
              ? (text + .05) / (ground + .05)
              : (ground + .05) / (text + .05);
          expect(contrast, greaterThan(4.5), reason: '$gradient on $color');
        }
      }
    });

    testWidgets('code looks like code, and nothing else does', (tester) async {
      String? familyOf(String text) => tester
          .renderObject<RenderParagraph>(find
              .descendant(
                of: find.textContaining(text),
                matching: find.byType(RichText),
                matchRoot: true,
              )
              .last)
          .text
          .style!
          .fontFamily;

      final netra = Netra(
        disableDebugConsoleLogs: true,
        networkCapture: NetraNetworkCapture.full,
      )
        ..log('a sentence', stackTrace: StackTrace.fromString('#0 main'))
        ..database(target: 'language', value: 'en', source: 'Prefs');
      await tester.runAsync(() => send(netra));
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      const figtree = 'packages/netra/Figtree';
      expect(familyOf('a sentence'), figtree);
      expect(familyOf('language'), 'monospace');
      expect(familyOf('Prefs'), figtree);

      await tester.tap(find.text('a sentence'));
      await tester.pumpAndSettle();
      expect(familyOf('a sentence'), figtree);
      expect(familyOf('#0 main'), 'monospace');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('POST'));
      await tester.pumpAndSettle();
      expect(familyOf('200 OK'), figtree);
      expect(familyOf('http'), 'monospace');
      expect(familyOf('token: '), 'monospace');
    });

    testWidgets("an app's own theme keeps its own font", (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: NetraDashboardScreen(Netra(
          theme: (_) => ThemeData(fontFamily: 'Mine'),
          disableDebugConsoleLogs: true,
        )),
      ));
      for (final text in ['Console', 'Nothing logged yet', 'All']) {
        expect(
            tester
                .renderObject<RenderParagraph>(find.text(text))
                .text
                .style!
                .fontFamily,
            'Mine');
      }
    });

    testWidgets('a phone gets a sheet, which closes in every way',
        (tester) async {
      _resize(const Size(390, 800));
      final netra = build()..inspect('user', () => 1);
      // Also in an app without Material.
      await tester.pumpWidget(CupertinoApp(home: NetraDashboardScreen(netra)));
      final row = find.text('Live values');
      for (final close in <Future<void> Function()>[
        () => tester.tap(find.byTooltip('Close')),
        () => tester.tapAt(const Offset(100, 100)),
        () => tester.binding.handlePopRoute(),
      ]) {
        await tester.tap(find.text('Tools'));
        await tester.pumpAndSettle();
        expect(row, findsOneWidget);
        expect(tester.getRect(row).top, greaterThan(400));
        await close();
        await tester.pumpAndSettle();
        expect(row, findsNothing);
        expect(find.byType(NetraDashboardScreen), findsOneWidget);
      }
    });

    testWidgets('segments stack when large text needs the room',
        (tester) async {
      for (final (scale, areStacked) in [(1.0, false), (2.0, true)]) {
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Center(
              child: SizedBox(
                width: 288,
                child: NetraSegments<int>(
                  options: const [(1, 'Response'), (2, 'Request')],
                  selected: 1,
                  onSelected: (_) {},
                ),
              ),
            ),
          ),
        ));
        final first = tester.getRect(find.text('Response'));
        final second = tester.getRect(find.text('Request'));
        expect(second.top > first.bottom, areStacked);
        expect(
          tester.getSemantics(find.text('Response')),
          // Its successor is not in older Flutter versions.
          // ignore: deprecated_member_use
          containsSemantics(
            label: 'Response',
            isButton: true,
            isSelected: true,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true,
          ),
        );
      }
    });

    testWidgets('the password field says its name', (tester) async {
      final netra = build(password: 'right');
      final context = await pumpApp(tester);
      netra.openConsole(context);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Password'), findsOneWidget);
    });

    test('text can be read on every part of a gradient', () {
      for (final gradient in NetraGradient.values) {
        final text = gradient.foreground.computeLuminance();
        for (final color in gradient.colors) {
          for (final alpha in [0, NetraGradientBox.maxHighlightAlpha]) {
            final ground =
                Color.alphaBlend(gradient.highlight.withAlpha(alpha), color)
                    .computeLuminance();
            final contrast = text > ground
                ? (text + .05) / (ground + .05)
                : (ground + .05) / (text + .05);
            expect(contrast, greaterThan(4.5), reason: '$gradient on $color');
          }
        }
      }
    });
  });

  group('tree', () {
    Future<void> open(WidgetTester tester, Object? value) async {
      final netra = build()
        ..database(target: 'settings', value: value, source: 'prefs');
      await tester.pumpWidget(MaterialApp(
        key: UniqueKey(),
        home: NetraDashboardScreen(netra),
      ));
      await tester.tap(find.textContaining('settings = '));
      await tester.pumpAndSettle();
    }

    testWidgets('opens, closes and copies parts', (tester) async {
      final copied = watchClipboard(tester);
      await open(tester, {
        'theme': {
          'mode': 'dark',
          'sizes': [1, 2],
        },
        'empty': <String, Object?>{},
        'none': <Object?>[],
        'nothing': null,
      });
      expect(find.text('theme: {2}'), findsOneWidget);
      expect(find.text('empty: {}'), findsOneWidget);
      expect(find.text('none: []'), findsOneWidget);
      expect(find.text('nothing: null'), findsOneWidget);
      expect(find.text('mode: "dark"'), findsNothing);

      await tester.tap(find.text('theme: {2}'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('sizes: [2]'));
      await tester.pumpAndSettle();
      expect(find.text('1: 2'), findsOneWidget);

      await tester.tap(find.text('mode: "dark"'));
      expect(copied(), 'dark');
      await tester.longPress(find.text('sizes: [2]'));
      expect(copied(), '[\n  1,\n  2\n]');
      expect(find.text('1: 2'), findsOneWidget);

      await tester.tap(find.text('theme: {2}'));
      await tester.pumpAndSettle();
      expect(find.text('mode: "dark"'), findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('reads JSON text, and leaves other text as it is',
        (tester) async {
      await open(tester, '{"language":"en"}');
      expect(find.text('language: "en"'), findsOneWidget);

      for (final text in ['{"language":', '[not json]', 'plain', '{}', '7']) {
        await open(tester, text);
        expect(find.text(text), findsOneWidget);
        expect(find.text('View as text'), findsNothing);
      }
    });

    testWidgets('builds only the rows near the screen', (tester) async {
      await open(tester, [for (var i = 0; i < 1000; i++) 'item $i']);
      expect(find.text('0: "item 0"'), findsOneWidget);
      expect(find.textContaining('"item '), findsAtLeastNWidgets(5));
      expect(find.textContaining('"item ').evaluate().length, lessThan(40));
    });
  });

  group('live values', () {
    testWidgets('are read when opened and again on refresh', (tester) async {
      var reads = 0;
      final netra = build();
      final context = await pumpApp(tester, observed: netra);
      netra
        ..clear()
        ..inspect(
            'count',
            () async => {
                  'reads': ++reads,
                  'more': {'a': 1}
                });
      netra.openConsole(context);
      await tester.pumpAndSettle();
      expect(reads, 0);

      await openLive(tester, 'count');
      expect(find.text('reads: 1'), findsOneWidget);
      await tester.tap(find.text('more: {1}'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pumpAndSettle();
      expect(find.text('reads: 2'), findsOneWidget);
      expect(find.text('a: 1'), findsOneWidget, reason: 'stays open');
      expect(netra.logs.value, isEmpty);
    });

    testWidgets('a slow read does not replace a newer one', (tester) async {
      final reads = <Completer<Object?>>[];
      final netra = build()
        ..inspect('slow', () {
          reads.add(Completer());
          return reads.last.future;
        });
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Live values'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('slow'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(NetraShimmer), findsOneWidget);

      await tester.tap(find.byTooltip('Refresh'));
      reads[1].complete('new');
      await tester.pumpAndSettle();
      reads[0].complete('old');
      await tester.pumpAndSettle();
      expect(find.text('new'), findsOneWidget);
    });

    testWidgets('hide secrets, also in errors', (tester) async {
      final netra = build()
        ..inspect('user', () => {'token': _secret, 'name': 'A'})
        ..inspect('access_token', () => _secret)
        ..inspect('text', () => '{"password":"$_secret"}')
        ..inspect('broken', () => throw StateError('password=$_secret'));
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      for (final name in ['user', 'access_token', 'text', 'broken']) {
        await openLive(tester, name);
        expect(find.textContaining('[redacted]'), findsOneWidget);
        expect(find.textContaining(_secret), findsNothing);
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
      }
      expect(tester.takeException(), isNull);
    });

    test('a name keeps its latest reader until that one is removed', () {
      final netra = build();
      final removeOld = netra.inspect('user', () => 1);
      final removeNew = netra.inspect('user', () => 2);
      removeOld();
      expect(netra.inspectors.single.read(), 2);
      removeNew();
      expect(netra.inspectors, isEmpty);

      final off = build(enabled: false);
      off.inspect('user', () => 1)();
      expect((off..inspect('user', () => 1)).inspectors, isEmpty);
    });

    testWidgets('the Tools button shows only when it has something',
        (tester) async {
      for (final (live, tab) in [
        (false, false),
        (true, false),
        (false, true),
        (true, true),
      ]) {
        final netra = build(customTab: tab ? const Text('tab') : null);
        if (live) netra.inspect('user', () => 1);
        await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          home: NetraDashboardScreen(netra),
        ));
        expect(find.text('Tools'), live || tab ? findsOneWidget : findsNothing);
        if (!live && !tab) continue;
        await tester.tap(find.text('Tools'));
        await tester.pumpAndSettle();
        expect(find.text('Live values'), live ? findsOneWidget : findsNothing);
        expect(find.text('Custom'), tab ? findsOneWidget : findsNothing);
      }
    });
  });

  group('tablet', () {
    const tablet = Size(1180, 820);
    const upright = Size(820, 1180);
    const phone = Size(400, 800);
    const noChoice = 'Choose an entry to see its details';

    Future<void> resize(WidgetTester tester, Size size) async {
      _resize(size);
      await tester.pumpAndSettle();
    }

    Future<Netra> open(WidgetTester tester, {Size size = tablet}) async {
      _resize(size);
      final netra = build();
      final context = await pumpApp(tester, observed: netra);
      netra
        ..clear()
        ..log('apple')
        ..log('banana')
        ..database(target: 'language', value: {'code': 'en'}, source: 'prefs');
      netra.openConsole(context);
      await tester.pumpAndSettle();
      return netra;
    }

    Finder details(String text) => find.descendant(
          of: find.byType(NetraEntryDetailsScreen),
          matching: find.text(text),
        );

    testWidgets('has two panes only where both fit', (tester) async {
      for (final (size, scale, areTwo) in const [
        (Size(320, 568), 1.0, false),
        (Size(700, 330), 1.0, false),
        (Size(844, 390), 1.0, false),
        (Size(507, 1024), 1.0, false),
        (Size(744, 1133), 1.0, true),
        (Size(820, 1180), 1.0, true),
        (Size(1180, 820), 1.0, true),
        (Size(820, 1180), 2.0, false),
      ]) {
        _resize(size);
        final netra = build(capture: NetraNetworkCapture.full)
          ..inspect('user', () => {'id': 1})
          ..log('A long message ' * 30, source: 'Somewhere');
        await tester.runAsync(() => send(netra));
        await tester.pumpWidget(MaterialApp(
          key: UniqueKey(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: NetraDashboardScreen(netra),
        ));
        final reason = '$size at $scale';
        expect(find.text(noChoice), areTwo ? findsOneWidget : findsNothing,
            reason: reason);
        if (areTwo) {
          expect(tester.getSize(find.byType(ListView)).width,
              (size.width * .38).clamp(320, 420),
              reason: reason);
        }

        await tester.tap(find.text('POST'));
        await tester.pumpAndSettle();
        expect(find.text('200 OK'), findsOneWidget, reason: reason);
        expect(find.byType(NetraDashboardScreen),
            areTwo ? findsOneWidget : findsNothing,
            reason: reason);
        if (!areTwo) {
          await tester.tap(find.byType(BackButton));
          await tester.pumpAndSettle();
        }
        await openLive(tester, 'user');
        expect(find.text('id: 1'), findsOneWidget, reason: reason);
        expect(tester.takeException(), isNull, reason: reason);
      }
    });

    testWidgets('a tap shows the details without a page or an entry',
        (tester) async {
      final semantics = tester.ensureSemantics();
      final netra = await open(tester);
      await tester.tap(find.text('apple'));
      await tester.pumpAndSettle();
      expect(details('apple'), findsOneWidget);
      expect(find.byType(NetraDashboardScreen), findsOneWidget);
      expect(netra.logs.length, 3);
      expect(
        tester.getSemantics(find.text('apple').first),
        // ignore: deprecated_member_use
        containsSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(find.text('banana')),
        // ignore: deprecated_member_use
        containsSemantics(isSelected: false),
      );

      // Another entry starts over, with its own sections.
      await tester.tap(find.textContaining('language = '));
      await tester.pumpAndSettle();
      expect(details('code: "en"'), findsOneWidget);
      expect(details('apple'), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('app page'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('choice, search, filter and scroll survive rotation',
        (tester) async {
      final netra = await open(tester);
      for (var i = 0; i < 100; i++) {
        netra.log('apple $i');
      }
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'apple');
      await tester.ensureVisible(find.text('Logs 102'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Logs 102'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('apple 98'));
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();
      double offset() => tester
          .state<ScrollableState>(find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ))
          .position
          .pixels;
      final before = offset();
      expect(before, greaterThan(500));

      void check({required bool areTwo}) {
        expect(details('apple 98'), areTwo ? findsOneWidget : findsNothing);
        expect(find.widgetWithText(TextField, 'apple'), findsOneWidget);
        expect(
          tester
              .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Logs 102'))
              .selected,
          isTrue,
        );
        expect(offset(), before);
      }

      for (final size in [upright, phone, tablet, phone, upright]) {
        await resize(tester, size);
        check(areTwo: size != phone);
      }

      // The same rows open a page once there is one pane.
      await resize(tester, phone);
      await tester.tap(find.textContaining('apple ').first);
      await tester.pumpAndSettle();
      expect(find.byType(NetraDashboardScreen), findsNothing);
      expect(find.byType(NetraEntryDetailsScreen), findsOneWidget);
    });

    testWidgets('a keyboard, new entries and filters keep the details',
        (tester) async {
      final netra = await open(tester);
      await tester.tap(find.text('apple'));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 450);
      await tester.pumpAndSettle();
      expect(details('apple'), findsOneWidget);
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();

      netra.log('cherry');
      await tester.pumpAndSettle();
      expect(find.text('cherry'), findsOneWidget);
      expect(details('apple'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'cherry');
      await tester.pumpAndSettle();
      expect(find.text('apple'), findsOneWidget, reason: 'only the details');
      expect(details('apple'), findsOneWidget);
    });

    testWidgets('a dropped entry stays, clearing empties the pane',
        (tester) async {
      _resize(tablet);
      final netra = build(length: 2)
        ..log('first')
        ..log('second');
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.tap(find.text('first'));
      netra
        ..log('third')
        ..log('fourth');
      await tester.pumpAndSettle();
      expect(find.text('first'), findsOneWidget);
      expect(details('first'), findsOneWidget);

      await tester.tap(find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('More'),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();
      expect(find.text(noChoice), findsOneWidget);
      expect(find.byType(NetraEntryDetailsScreen), findsNothing);
      expect(
        tester
            .getSize(find
                .descendant(
                  of: find.byType(SnackBar),
                  matching: find.byType(Material),
                )
                .first)
            .width,
        480,
      );
      await tester.pumpAndSettle(const Duration(seconds: 7));
    });

    testWidgets('a value is read only when chosen, not again by rotation',
        (tester) async {
      _resize(tablet);
      final reads = <String>[];
      final slow = Completer<Object?>();
      final netra = build()
        ..inspect('one', () {
          reads.add('one');
          return slow.future;
        })
        ..inspect('two', () {
          reads.add('two');
          return 'second value';
        });
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Live values'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a value to read it'), findsOneWidget);
      expect(reads, isEmpty);

      await tester.tap(find.text('one'));
      await tester.pump();
      await tester.tap(find.text('two'));
      await tester.pumpAndSettle();
      slow.complete('first value');
      await tester.pumpAndSettle();
      expect(find.text('second value'), findsOneWidget);
      expect(find.text('first value'), findsNothing);

      await resize(tester, phone);
      expect(find.text('second value'), findsNothing);
      await resize(tester, upright);
      expect(find.text('second value'), findsOneWidget);
      expect(reads, ['one', 'two']);

      await tester.tap(find.byTooltip('Refresh'));
      await tester.pumpAndSettle();
      expect(reads, ['one', 'two', 'two']);
    });

    testWidgets('focus goes through the list before the details',
        (tester) async {
      await open(tester);
      await tester.tap(find.text('apple'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      await tester.pump();
      bool isInDetails() =>
          FocusManager.instance.primaryFocus!.context!
              .findAncestorWidgetOfExactType<NetraEntryDetailsScreen>() !=
          null;
      final order = <bool>[];
      for (var i = 0; i < 40 && !order.contains(true); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        order.add(isInDetails());
      }
      expect(order.last, isTrue);

      // Hidden details cannot be focused.
      await resize(tester, phone);
      for (var i = 0; i < 40; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(isInDetails(), isFalse);
      }
    });

    testWidgets('long facts and messages stay narrow, code does not',
        (tester) async {
      _resize(const Size(1600, 1000));
      final netra = build()
        ..log('word ' * 200, stackTrace: StackTrace.fromString('at ' * 500));
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.tap(find.textContaining('word '));
      await tester.pumpAndSettle();
      final message = find.descendant(
        of: find.byType(NetraEntryDetailsScreen),
        matching: find.textContaining('word '),
      );
      expect(tester.getSize(message).width, lessThanOrEqualTo(720));
      expect(tester.getSize(find.textContaining('at at')).width,
          greaterThan(1000));
    });

    testWidgets('mirrors from right to left', (tester) async {
      _resize(tablet);
      final netra = build()..log('apple');
      await tester.pumpWidget(MaterialApp(
        builder: (_, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        ),
        home: NetraDashboardScreen(netra),
      ));
      expect(tester.getTopRight(find.byType(ListView)).dx, tablet.width);
      await tester.tap(find.text('apple'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(NetraEntryDetailsScreen)),
        const Rect.fromLTRB(0, 68, 1180 - 420, 820),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a snack bar also fits a theme with fixed ones',
        (tester) async {
      _resize(tablet);
      final netra = Netra(
        disableDebugConsoleLogs: true,
        theme: (_) => ThemeData(
          snackBarTheme:
              const SnackBarThemeData(behavior: SnackBarBehavior.fixed),
        ),
      )..log('apple');
      await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
      await tester.longPress(find.text('apple'));
      await tester.pumpAndSettle();
      expect(find.text('Copied'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });
  });

  group('environments', () {
    late String current;
    late FutureOr<void> Function(NetraEnvironment) change;

    Future<Netra> open(WidgetTester tester) async {
      current = 'Staging';
      final netra = Netra(
        disableDebugConsoleLogs: true,
        environments: NetraEnvironments(
          all: const [
            NetraEnvironment('Staging', details: 'https://staging.example.com'),
            NetraEnvironment('Production'),
          ],
          current: () => current,
          onChange: (next) => change(next),
        ),
      );
      final context = await pumpApp(tester, observed: netra);
      netra
        ..clear()
        ..openConsole(context);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Environment: Staging'));
      await tester.pumpAndSettle();
      return netra;
    }

    Future<void> confirm(WidgetTester tester, String answer) async {
      await tester.tap(find.text('Production'));
      await tester.pumpAndSettle();
      expect(find.text('Switch to Production?'), findsOneWidget);
      await tester.tap(find.text(answer));
      await tester.pump();
    }

    testWidgets('switch after a yes, and wait for the app', (tester) async {
      final done = Completer<void>();
      final asked = <String>[];
      change = (next) async {
        asked.add(next.name);
        await done.future;
        current = next.name;
      };
      final netra = await open(tester);
      final address = find.text('https://staging.example.com');
      expect(tester.widget<Text>(address).style!.fontFamily, 'monospace');

      await tester.tap(find.text('Staging'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      await confirm(tester, 'Cancel');
      await tester.pumpAndSettle();
      expect(asked, isEmpty);

      await confirm(tester, 'Switch');
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Production'));
      await tester.pump();
      expect(asked, ['Production']);

      done.complete();
      await tester.pumpAndSettle();
      expect(find.text('Now using Production'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        (netra.logs.value.single as PlainNetraEntry).message,
        'Environment: Staging → Production',
      );
    });

    testWidgets('show why it failed, with secrets hidden', (tester) async {
      change = (_) => throw StateError('password=$_secret');
      final netra = await open(tester);
      await confirm(tester, 'Switch');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Could not switch to Production.'),
        findsOneWidget,
      );
      expect(find.textContaining(_secret), findsNothing);
      expect(netra.logs.value.single.isProblem, isTrue);
      expect('${netra.logs.value.single}', isNot(contains(_secret)));
      expect(current, 'Staging');
    });

    testWidgets('the app may close the console while it switches',
        (tester) async {
      final done = Completer<void>();
      change = (next) async {
        await done.future;
        current = next.name;
      };
      await open(tester);
      await confirm(tester, 'Switch');
      await tester.pumpWidget(const SizedBox());
      done.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(current, 'Production');
    });
  });

  group('motion', () {
    Widget app(Netra netra, {bool isReduced = false}) => MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: isReduced),
            child: child!,
          ),
          home: NetraDashboardScreen(netra),
        );

    bool isTinted(WidgetTester tester, String text) {
      final box = find.descendant(
        of: find.ancestor(
          of: find.text(text),
          matching: find.byType(NetraArrival),
        ),
        matching: find.byType(ColoredBox),
      );
      if (box.evaluate().isEmpty) return false;
      final color = tester.widget<ColoredBox>(box.first).color;
      return color != color.withAlpha(0);
    }

    testWidgets('a new entry is tinted for a moment, a burst is not',
        (tester) async {
      final netra = build()..log('old');
      await tester.pumpWidget(app(netra));
      expect(isTinted(tester, 'old'), isFalse);

      netra.log('new');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(isTinted(tester, 'new'), isTrue);
      netra.log('soon after');
      await tester.pump();
      expect(isTinted(tester, 'soon after'), isFalse);
      await tester.pumpAndSettle();
      expect(isTinted(tester, 'new'), isFalse);

      for (var i = 0; i < 100; i++) {
        netra.log('burst $i');
      }
      await tester.pump();
      await tester.pump();
      expect(isTinted(tester, 'burst 99'), isFalse);

      netra.log('later');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(isTinted(tester, 'later'), isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('less motion: nothing moves', (tester) async {
      final netra = build()
        ..log('old')
        ..inspect(
            'user',
            () => {
                  'a': {'b': 1}
                });
      await tester.pumpWidget(app(netra, isReduced: true));
      netra.log('new');
      await tester.pump();
      await tester.pump();
      expect(isTinted(tester, 'new'), isFalse);

      final press = await tester.startGesture(
        tester.getCenter(find.text('Tools')),
      );
      await tester.pump();
      expect(
        tester
            .widget<AnimatedScale>(find.ancestor(
              of: find.text('Tools'),
              matching: find.byType(AnimatedScale),
            ))
            .scale,
        1,
      );
      await press.cancel();
      await openLive(tester, 'user');
      await tester.tap(find.byTooltip('Refresh'));
      await tester.pump();
      await tester.tap(find.text('a: {1}'));
      await tester.pump();
      await tester.pump();
      expect(find.text('b: 1'), findsOneWidget);
    });

    testWidgets('copying shows a tick for a moment', (tester) async {
      watchClipboard(tester);
      final netra = build()..log('hello');
      await tester.pumpWidget(app(netra));
      await tester.tap(find.text('hello'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Copy all'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(NetraIcons.check), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(find.byIcon(NetraIcons.check), findsNothing);
    });

    testWidgets('a wrong password shakes the field', (tester) async {
      final netra = build(password: '1234');
      final context = await pumpApp(tester);
      netra.openConsole(context);
      await tester.pumpAndSettle();
      final field = find.byType(TextField);
      final rest = tester.getTopLeft(field).dx;
      await tester.enterText(field, 'no');
      await tester.tap(find.text('Unlock'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.getTopLeft(field).dx, isNot(rest));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(field).dx, closeTo(rest, .01));
    });
  });
}
