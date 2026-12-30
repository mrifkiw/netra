import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netra/netra.dart';
import 'package:netra/src/console/netra_cutout.dart';
import 'package:netra/src/console/netra_notch.dart';

const _iPhone = MediaQueryData(
  size: Size(393, 852),
  padding: EdgeInsets.only(top: 59, bottom: 34),
  viewPadding: EdgeInsets.only(top: 59, bottom: 34),
);

MediaQueryData _android(Rect hole) => MediaQueryData(
      size: const Size(412, 915),
      padding: const EdgeInsets.only(top: 40),
      viewPadding: const EdgeInsets.only(top: 40),
      displayFeatures: [
        DisplayFeature(
          bounds: hole,
          type: DisplayFeatureType.cutout,
          state: DisplayFeatureState.unknown,
        ),
      ],
    );

const _centredHole = Rect.fromLTRB(191, 0, 221, 36);

void main() {
  final iOS = TargetPlatformVariant.only(TargetPlatform.iOS);
  final android = TargetPlatformVariant.only(TargetPlatform.android);
  final notch = find.byType(NetraNotch);
  final open = find.text('Open console');
  final console = find.byType(NetraDashboardScreen);

  Netra build({
    bool notch = true,
    String? password,
    void Function(BuildContext)? onLongPress,
    void Function(BuildContext)? onDoubleTap,
  }) =>
      Netra(
        notch: notch,
        password: password,
        ignorePassword: false,
        onRocketLongPressed: onLongPress,
        onRocketDoubleTapped: onDoubleTap,
        disableDebugConsoleLogs: true,
        environments: NetraEnvironments(
          all: const [NetraEnvironment('Staging', shortName: 'STG')],
          current: () => 'Staging',
          onChange: (_) {},
        ),
      );

  Future<void> pump(
    WidgetTester tester,
    Netra netra, {
    MediaQueryData media = _iPhone,
    Widget home = const Scaffold(body: Center(child: Text('home'))),
    GlobalKey<NavigatorState>? navigator,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = media.size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      builder: (context, child) => MediaQuery(
        data: media,
        child: Builder(builder: (context) => netra.builder(context, child)),
      ),
      home: home,
    ));
    await tester.pumpAndSettle();
  }

  void request(Netra netra, int status) => netra.network(
        request: const NetworkRequestNetraEntry(
          method: 'get',
          url: 'https://example.com/items',
          headers: null,
        ),
        response: NetworkResponseNetraEntry(
          statusCode: status,
          headers: null,
          body: null,
        ),
      );

  group('cutout', () {
    testWidgets('is estimated for a Dynamic Island', (_) async {
      expect(
        netraCutoutOf(_iPhone),
        const Rect.fromLTWH(133.5, 11, 126, 37),
      );
      expect(
        netraCutoutOf(_iPhone.copyWith(
          viewPadding: const EdgeInsets.only(top: 47),
        )),
        isNull,
      );
      expect(
        netraCutoutOf(_iPhone.copyWith(size: const Size(852, 393))),
        isNull,
      );
    }, variant: iOS);

    testWidgets('is one small centred camera hole', (_) async {
      Rect? of(Rect hole) => netraCutoutOf(_android(hole));
      expect(of(_centredHole), const Rect.fromLTRB(191, 6, 221, 36));
      expect(of(const Rect.fromLTRB(20, 0, 50, 36)), isNull);
      expect(of(const Rect.fromLTRB(106, 0, 306, 36)), isNull);
      expect(netraCutoutOf(_iPhone), isNull);
    }, variant: android);
  });

  test('environments have a short label', () {
    String of(String name) => NetraEnvironment(name).label;
    expect(of('Staging'), 'STA');
    expect(of('test'), 'TEST');
    expect(of('Production QA'), 'PQ');
    expect(of(''), '');
    expect(const NetraEnvironment('Staging', shortName: 'STG').label, 'STG');
  });

  testWidgets('the pill keeps the camera free and its panel opens the console',
      (tester) async {
    final netra = build();
    await pump(tester, netra);
    final cutout = netraCutoutOf(_iPhone)!;
    expect(
      tester.getRect(find.text('STG')).right,
      lessThanOrEqualTo(cutout.left),
    );
    request(netra, 500);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('1')).left,
      greaterThanOrEqualTo(cutout.right),
    );

    await tester.tap(find.text('STG'));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Staging')).top,
      greaterThan(cutout.bottom),
    );
    expect(find.text('1 new problem'), findsOneWidget);
    expect(find.text('GET /items'), findsOneWidget);

    await tester.tapAt(const Offset(200, 800));
    await tester.pumpAndSettle();
    expect(open, findsNothing);

    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(console, findsOneWidget);
    expect(notch.hitTestable(), findsNothing);
    expect(netra.button.isPanelOpen.value, isFalse);

    netra.closeConsole();
    await tester.pumpAndSettle();
    expect(find.text('STG').hitTestable(), findsOneWidget);
    expect(find.text('1'), findsNothing);
  }, variant: iOS);

  testWidgets('a locked console hides the last request', (tester) async {
    final netra = build(password: 'secret');
    await pump(tester, netra);
    request(netra, 200);
    await tester.tap(find.text('STG'));
    await tester.pumpAndSettle();
    expect(open, findsOneWidget);
    expect(find.text('GET /items'), findsNothing);
  }, variant: iOS);

  testWidgets('back closes the panel before a page of the app', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    final netra = build();
    await pump(tester, netra,
        media: _android(_centredHole), navigator: navigator);
    unawaited(navigator.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('second'))),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('STG'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(open, findsNothing);
    expect(find.text('second'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  }, variant: android);

  testWidgets('it opens from just below the status bar', (tester) async {
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    final media = isIOS ? _iPhone : _android(_centredHole);
    final y = media.viewPadding.top + 10;
    var taps = 0;
    await pump(
      tester,
      build(),
      media: media,
      home: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => taps++,
        child: const SizedBox.expand(),
      ),
    );
    await tester.tapAt(Offset(40, y));
    expect(taps, 1);
    await tester.tapAt(Offset(media.size.width / 2, y));
    await tester.pumpAndSettle();
    expect(open, findsOneWidget);
    expect(taps, 1);
  },
      variant: const TargetPlatformVariant(
          {TargetPlatform.iOS, TargetPlatform.android}));

  testWidgets('turning the phone brings the button and closes the panel',
      (tester) async {
    final netra = build();
    await pump(tester, netra);
    await tester.tap(find.text('STG'));
    await tester.pumpAndSettle();
    await pump(
      tester,
      netra,
      media: const MediaQueryData(size: Size(852, 393)),
    );
    expect(tester.takeException(), isNull);
    expect(notch, findsNothing);
    expect(netra.isOverlayAttached, isTrue);
    expect(netra.button.isPanelOpen.value, isFalse);
  }, variant: iOS);

  testWidgets('can be turned off or hidden', (tester) async {
    final netra = build();
    await pump(tester, netra);
    netra.button.isHidden.value = true;
    await tester.pumpAndSettle();
    expect(notch, findsNothing);

    await tester.pumpWidget(const SizedBox());
    final plain = build(notch: false);
    await pump(tester, plain);
    expect(notch, findsNothing);
    expect(plain.isOverlayAttached, isTrue);
  }, variant: iOS);

  testWidgets('a long press runs the callback of the app', (tester) async {
    await pump(
      tester,
      build(
        onLongPress: (context) => showDialog<void>(
          context: context,
          builder: (_) => const AlertDialog(title: Text('mine')),
        ),
      ),
    );
    await tester.longPress(find.text('STG'));
    await tester.pumpAndSettle();
    expect(find.text('mine'), findsOneWidget);
  }, variant: iOS);

  testWidgets('one tap opens the panel, two run the callback of the app',
      (tester) async {
    var doubles = 0;
    await pump(
      tester,
      build(onDoubleTap: (_) => doubles++, onLongPress: (_) {}),
    );
    await tester.tap(find.text('STG'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('STG'));
    await tester.pumpAndSettle();
    expect(doubles, 1);
    expect(open, findsNothing);

    await tester.tap(find.text('STG'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(doubles, 1);
    expect(open, findsOneWidget);
  }, variant: iOS);

  testWidgets('large text fits, and screen readers hear the words',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final netra = build();
    await pump(
      tester,
      netra,
      media: _iPhone.copyWith(textScaler: const TextScaler.linear(2)),
    );
    request(netra, 500);
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Console, Staging, 1 new problem'),
      findsOneWidget,
    );
    await tester.tap(find.text('STG'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.bySemanticsLabel('Close panel'), findsOneWidget);
    // In what screen readers get; the widget itself keeps its old label.
    expect(find.semantics.byLabel('home'), findsNothing);
    await tester.tapAt(const Offset(200, 800));
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('home'), findsOne);
    semantics.dispose();
  }, variant: iOS);
}
