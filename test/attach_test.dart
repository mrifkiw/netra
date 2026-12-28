import 'dart:async';
import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netra/netra.dart';
import 'package:netra/src/console/ui/netra_icons.dart';

class _Pushes extends NavigatorObserver {
  int count = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => count++;
}

/// A router with a list of pages, the smallest that can go back.
class _Router extends RouterDelegate<Object>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Object> {
  final pages = <String>['home'];

  @override
  final navigatorKey = GlobalKey<NavigatorState>();

  void go(String page) {
    pages.add(page);
    notifyListeners();
  }

  @override
  Widget build(BuildContext context) => Navigator(
        key: navigatorKey,
        pages: [
          for (final page in pages)
            MaterialPage<void>(
              key: ValueKey(page),
              child: Scaffold(body: Text(page)),
            ),
        ],
        // ignore: deprecated_member_use
        onPopPage: (route, result) {
          if (!route.didPop(result)) return false;
          pages.removeLast();
          return true;
        },
      );

  @override
  Future<void> setNewRoutePath(Object configuration) async {}
}

void main() {
  final button = find.byIcon(NetraIcons.terminal);
  final console = find.byType(NetraDashboardScreen);
  final app = GlobalKey<NavigatorState>();

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView!
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800);
    addTearDown(TestWidgetsFlutterBinding
        .instance.platformDispatcher.implicitView!.reset);
  });

  Netra build({
    bool enabled = true,
    bool floatingButton = true,
    String? password,
    void Function(BuildContext)? onLongPress,
    void Function(BuildContext)? onDoubleTap,
    List<NetraTool> tools = const [],
  }) =>
      Netra(
        enabled: enabled,
        floatingButton: floatingButton,
        password: password,
        ignorePassword: false,
        onRocketLongPressed: onLongPress,
        onRocketDoubleTapped: onDoubleTap,
        tools: tools,
        disableDebugConsoleLogs: true,
      );

  Future<void> pump(
    WidgetTester tester,
    Netra netra, {
    Widget home = const Scaffold(body: Text('home')),
    List<NavigatorObserver> observers = const [],
    Key? key,
  }) async {
    await tester.pumpWidget(MaterialApp(
      key: key,
      navigatorKey: app,
      navigatorObservers: observers,
      builder: netra.builder,
      home: home,
    ));
    await tester.pump();
  }

  void push(String text) => app.currentState!.push<void>(
        MaterialPageRoute(builder: (_) => Scaffold(body: Text(text))),
      );

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Android's back gesture, from start to end.
  Future<void> swipeBack(WidgetTester tester) async {
    Future<void> send(String method, [Object? arguments]) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec()
            .encodeMethodCall(MethodCall(method, arguments)),
        (_) {},
      );
      await tester.pump();
    }

    Map<String, Object?> at(double progress) => {
          'touchOffset': [5.0 + 100 * progress, 300.0],
          'progress': progress,
          'swipeEdge': 0,
        };
    await send('startBackGesture', at(0));
    await send('updateBackGestureProgress', at(.6));
    await send('commitBackGesture');
    await tester.pumpAndSettle();
  }

  group('button', () {
    testWidgets('shows without attach, above pages and dialogs',
        (tester) async {
      final netra = build();
      await pump(tester, netra);
      expect(button.hitTestable(), findsOneWidget);
      expect(netra.isOverlayAttached, isTrue);

      push('second');
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);

      unawaited(showDialog<void>(
        context: app.currentState!.overlay!.context,
        builder: (_) => const AlertDialog(title: Text('dialog')),
      ));
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
    });

    testWidgets('survives a replaced MaterialApp', (tester) async {
      final netra = build();
      await pump(tester, netra, key: const ValueKey(1));
      await pump(
        tester,
        netra,
        key: const ValueKey(2),
        home: const Text('other'),
      );
      await tester.pump();
      expect(button, findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(console, findsOneWidget);
    });

    testWidgets('leaves touches beside it to the app', (tester) async {
      var taps = 0;
      await pump(
        tester,
        build(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              height: 200,
              width: 400,
              child: TextButton(onPressed: () => taps++, child: const Text('')),
            ),
          ),
        ),
      );
      final place = tester.getRect(button);
      await tester.tapAt(place.centerLeft - const Offset(40, 0));
      expect(taps, 1);
    });

    testWidgets(
        'attach(visible: false), hiding and floatingButton keep it away',
        (tester) async {
      final quiet = build()..attach(visible: false);
      await pump(tester, quiet);
      expect(button, findsNothing);
      quiet.attach();
      await tester.pump();
      expect(button, findsOneWidget);
      quiet.attach(visible: false);
      await tester.pump();
      expect(button, findsOneWidget);
      quiet.button.isHidden.value = true;
      await tester.pump();
      expect(button, findsNothing);
      quiet.button.reveal();
      await tester.pump();
      expect(button, findsOneWidget);

      await pump(tester, build(floatingButton: false), key: UniqueKey());
      expect(button, findsNothing);
    });

    testWidgets('can be asked for while a page is built', (tester) async {
      final netra = build()..attach(visible: false);
      await pump(tester, netra);
      app.currentState!.push<void>(MaterialPageRoute(builder: (_) {
        netra.attach();
        return const Text('page');
      }));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(button, findsOneWidget);
    });

    testWidgets('avoids the keyboard, and keeps its place in another app',
        (tester) async {
      final netra = build();
      await pump(tester, netra);
      await tester.drag(button, const Offset(-300, 300));
      await tester.pumpAndSettle();
      final rest = tester.getRect(button);
      expect(rest.center.dx, lessThan(100));
      expect(rest.center.dy, greaterThan(600));
      expect(netra.button.position.value.dx, 0);

      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getRect(button).bottom, lessThan(500));
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(tester.getRect(button), rest);

      await pump(tester, netra, key: UniqueKey());
      await tester.pumpAndSettle();
      expect(tester.getRect(button), rest);
    });

    testWidgets('its callbacks can open a dialog', (tester) async {
      void open(BuildContext context, String text) => showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(title: Text(text)),
          );
      await pump(
        tester,
        build(
          onLongPress: (context) => open(context, 'long'),
          onDoubleTap: (context) => open(context, 'double'),
        ),
      );
      await tester.longPress(button);
      await tester.pumpAndSettle();
      expect(find.text('long'), findsOneWidget);
      app.currentState!.pop();
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump(kDoubleTapMinTime);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('double'), findsOneWidget);
    });

    testWidgets('is as small for a screen reader as it looks', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, build());
      final node = tester.getSemantics(find.bySemanticsLabel('Open console'));
      expect(node.rect.size, const Size(52, 52));
      expect(find.bySemanticsLabel('home'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('counts new problems up to 9+ until the console opens',
        (tester) async {
      final semantics = tester.ensureSemantics();
      final netra = build();
      await pump(tester, netra);
      netra
        ..log('fine')
        ..log('careful', level: NetraLevel.warning);
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Open console, 1 new problem'),
        findsOneWidget,
      );

      for (var i = 0; i < 10; i++) {
        netra.log('bad', level: NetraLevel.error);
      }
      await tester.pumpAndSettle();
      expect(find.text('9+'), findsOneWidget);
      expect(netra.button.newProblems.value, 11);

      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      netra.log('seen', level: NetraLevel.error);
      await tester.pumpAndSettle();
      netra.closeConsole();
      await tester.pumpAndSettle();
      expect(netra.button.newProblems.value, 0);
      expect(find.bySemanticsLabel('Open console'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('its number fits large text', (tester) async {
      final netra = build();
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, netra);
      for (var i = 0; i < 10; i++) {
        netra.log('bad', level: NetraLevel.error);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.text('9+')).right, lessThan(400));
    });
  });

  group('console', () {
    testWidgets('opens once, without a context or a trace in the app',
        (tester) async {
      final pushes = _Pushes();
      final netra = build();
      await pump(tester, netra, observers: [pushes]);
      final before = pushes.count;
      var closed = false;
      unawaited(netra.openConsole().then((_) => closed = true));
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      expect(console, findsOneWidget);
      expect(button.hitTestable(), findsNothing);
      expect(pushes.count, before);
      expect(closed, isFalse);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(console, findsNothing);
      expect(closed, isTrue);
      expect(find.text('home').hitTestable(), findsOneWidget);
      expect(button.hitTestable(), findsOneWidget);
    });

    testWidgets('can open again while it closes', (tester) async {
      final netra = build();
      await pump(tester, netra);
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      netra.closeConsole();
      await tester.pump(const Duration(milliseconds: 50));
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      expect(console, findsOneWidget);
      await back(tester);
      expect(console, findsNothing);
      expect(find.text('home').hitTestable(), findsOneWidget);
    });

    testWidgets('stays when the app starts over', (tester) async {
      final netra = build();
      await pump(tester, netra);
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      unawaited(app.currentState!.pushAndRemoveUntil<void>(
        MaterialPageRoute(builder: (_) => const Scaffold(body: Text('login'))),
        (_) => false,
      ));
      await tester.pumpAndSettle();
      expect(console, findsOneWidget);
      await back(tester);
      expect(find.text('login').hitTestable(), findsOneWidget);
    });

    testWidgets('keeps the state of the app and closes its keyboard',
        (tester) async {
      final netra = build();
      await pump(
        tester,
        netra,
        home: const Scaffold(body: TextField(autofocus: true)),
      );
      await tester.enterText(find.byType(TextField), 'typed');
      expect(tester.testTextInput.isVisible, isTrue);
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      await back(tester);
      expect(find.text('typed'), findsOneWidget);
    });

    testWidgets('locked: the field has the focus, lock closes it',
        (tester) async {
      final netra = build(password: 'right');
      await pump(tester, netra);
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      tester.testTextInput.enterText('right');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      expect(console, findsOneWidget);
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lock console'));
      await tester.pumpAndSettle();
      expect(console, findsNothing);
      expect(netra.isLocked, isTrue);
      expect(find.text('home').hitTestable(), findsOneWidget);
    });

    testWidgets('a tool can open a dialog and close the console',
        (tester) async {
      late BuildContext tool;
      final netra = build(tools: [
        NetraTool(
          label: 'Mine',
          icon: Icons.build,
          builder: (context) {
            tool = context;
            return const Text('my tool');
          },
        ),
      ]);
      await pump(tester, netra);
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mine'));
      await tester.pumpAndSettle();
      unawaited(showDialog<void>(
        context: tool,
        builder: (_) => const AlertDialog(title: Text('ask')),
      ));
      await tester.pumpAndSettle();
      expect(find.text('ask').hitTestable(), findsOneWidget);
      netra.closeConsole();
      await tester.pumpAndSettle();
      expect(find.text('home').hitTestable(), findsOneWidget);
    });

    testWidgets('works in Cupertino and plain apps', (tester) async {
      for (final make in <Widget Function(Netra)>[
        (netra) => CupertinoApp(
              builder: netra.builder,
              home: const Center(child: Text('home')),
            ),
        (netra) => WidgetsApp(
              color: const Color(0xFF000000),
              builder: netra.builder,
              pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
                settings: settings,
                pageBuilder: (context, _, __) => builder(context),
              ),
              home: const Center(child: Text('home')),
            ),
      ]) {
        final netra = build();
        await tester.pumpWidget(make(netra));
        await tester.pump();
        netra.log('bad', level: NetraLevel.error);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(console, findsOneWidget);
        await back(tester);
        expect(find.text('home').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('off: only the app', (tester) async {
      final netra = build(enabled: false);
      await pump(tester, netra);
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      expect(button, findsNothing);
      expect(find.text('home').hitTestable(), findsOneWidget);
    });
  });

  group('back', () {
    testWidgets('closes details, the console, then the page of the app',
        (tester) async {
      final netra = build()..log('entry');
      await pump(tester, netra);
      push('second');
      await tester.pumpAndSettle();
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      await tester.tap(find.text('entry'));
      await tester.pumpAndSettle();
      expect(console.hitTestable(), findsNothing);

      await back(tester);
      expect(console.hitTestable(), findsOneWidget);
      await back(tester);
      expect(console, findsNothing);
      expect(find.text('second').hitTestable(), findsOneWidget);
      await back(tester);
      expect(find.text('home').hitTestable(), findsOneWidget);
    });

    testWidgets('closes a sheet before the console', (tester) async {
      final netra = build()..inspect('user', () => 1);
      await pump(tester, netra);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
      expect(find.text('Live values'), findsOneWidget);

      await back(tester);
      expect(find.text('Live values'), findsNothing);
      expect(console, findsOneWidget);
      await back(tester);
      expect(console, findsNothing);
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('does the same in an app with a router', (tester) async {
      final netra = build();
      final router = _Router();
      await tester.pumpWidget(MaterialApp.router(
        builder: netra.builder,
        routerDelegate: router,
        backButtonDispatcher: RootBackButtonDispatcher(),
      ));
      router.go('second');
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(console, findsOneWidget);

      await back(tester);
      expect(console, findsNothing);
      expect(router.pages, ['home', 'second']);
      await back(tester);
      expect(router.pages, ['home']);
    });

    testWidgets("a swipe does not reach the app's pages behind the console",
        (tester) async {
      final netra = build()..log('entry');
      await pump(tester, netra);
      push('second');
      await tester.pumpAndSettle();
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      await tester.tap(find.text('entry'));
      await tester.pumpAndSettle();

      await swipeBack(tester);
      expect(console.hitTestable(), findsOneWidget);
      expect(app.currentState!.canPop(), isTrue);
      await swipeBack(tester);
      expect(console, findsNothing);
      expect(find.text('second').hitTestable(), findsOneWidget);
      await swipeBack(tester);
      expect(find.text('home').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('Android knows who handles it', (tester) async {
      final told = <bool>[];
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          told.add(call.arguments as bool);
        }
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

      final netra = build();
      await pump(tester, netra);
      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      expect(told.last, isTrue);

      // The app moves behind the console, which keeps the back button.
      push('second');
      await tester.pumpAndSettle();
      app.currentState!.pop();
      await tester.pumpAndSettle();
      expect(told.last, isTrue);

      await back(tester);
      expect(told.last, isFalse);

      unawaited(netra.openConsole());
      await tester.pumpAndSettle();
      push('second');
      await tester.pumpAndSettle();
      await back(tester);
      expect(told.last, isTrue);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  });

  group('without the builder', () {
    Future<void> pumpPlain(WidgetTester tester, {Key? key}) =>
        tester.pumpWidget(MaterialApp(
          key: key,
          navigatorKey: app,
          home: const Text('home'),
        ));

    testWidgets('opens once and can be closed', (tester) async {
      final netra = build()..log('entry');
      await pumpPlain(tester);
      final context = app.currentState!.overlay!.context;
      unawaited(netra.openConsole(context));
      unawaited(netra.openConsole(context));
      await tester.pumpAndSettle();
      await tester.tap(find.text('entry'));
      await tester.pumpAndSettle();
      netra.closeConsole();
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
      expect(app.currentState!.canPop(), isFalse);
      netra.closeConsole();
      expect(app.currentState!.canPop(), isFalse);
    });

    testWidgets('opens above a page with its own navigator', (tester) async {
      final netra = build();
      late BuildContext inner;
      await tester.pumpWidget(MaterialApp(
        navigatorKey: app,
        home: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (context) {
            inner = context;
            return const Text('tab');
          }),
        ),
      ));
      unawaited(netra.openConsole(inner));
      await tester.pumpAndSettle();
      expect(app.currentState!.canPop(), isTrue);
    });

    testWidgets('knows when the button is gone', (tester) async {
      final netra = build();
      await pumpPlain(tester, key: UniqueKey());
      netra.attach(context: app.currentContext!);
      await tester.pumpAndSettle();
      expect(netra.isOverlayAttached, isTrue);
      // Not with the same navigator key, which would bring its overlay along.
      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const Text('other')),
      );
      await tester.pump();
      expect(netra.isOverlayAttached, isFalse);
    });

    testWidgets('says what is missing', (tester) async {
      await expectLater(build().openConsole(), throwsAssertionError);
    });
  });

  group('captureErrors', () {
    testWidgets('records errors and keeps the earlier handlers',
        (tester) async {
      final onFlutterError = FlutterError.onError;
      final onError = PlatformDispatcher.instance.onError;
      final flutter = <Object>[];
      final platform = <Object>[];
      FlutterError.onError = (details) => flutter.add(details.exception);
      PlatformDispatcher.instance.onError = (error, _) {
        platform.add(error);
        return true;
      };
      final netra = build()
        ..captureErrors()
        ..captureErrors();
      build(enabled: false).captureErrors();

      FlutterError.reportError(FlutterErrorDetails(
        exception: StateError('password=S3CRET'),
        library: 'a library',
      ));
      FlutterError.reportError(
        const FlutterErrorDetails(exception: 'image', silent: true),
      );
      final isHandled = PlatformDispatcher.instance.onError!(
          StateError('late'), StackTrace.current);
      FlutterError.onError = onFlutterError;
      PlatformDispatcher.instance.onError = onError;

      expect(flutter, hasLength(2));
      expect(platform, hasLength(1));
      expect(isHandled, isTrue);
      final entries = netra.logs.value.cast<PlainNetraEntry>();
      expect(entries, hasLength(3));
      expect(entries[0].stackTrace, isNotNull);
      expect(entries[1].level, NetraLevel.warning);
      expect(entries[2].source, 'a library');
      expect('${entries[2]}', isNot(contains('S3CRET')));
      expect(netra.button.newProblems.value, 3);
    });
  });
}
