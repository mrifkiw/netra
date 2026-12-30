import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: implementation_imports
import 'package:netra/src/console/netra_empty_state.dart';
// ignore: implementation_imports
import 'package:netra/src/console/netra_theme.dart';

// Here and not in Netra's own tests, as its files have the path that an app
// sees only from outside the package.
void main() {
  final key = GlobalKey();

  Future<List<int>> pixels(WidgetTester tester) async =>
      (await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        return data!.buffer.asUint8List();
      }))!;

  for (final setting in ['normal', 'less motion', 'less motion on iOS']) {
    final isReduced = setting != 'normal';
    testWidgets(
        'an empty state ${isReduced ? 'stays still' : 'moves, then rests'}: '
        '$setting', (tester) async {
      if (setting == 'less motion on iOS') {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(reduceMotion: true);
        addTearDown(
            tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      }
      // Loaded here, as the test's own clock would never finish it.
      await tester.runAsync(() => ui.FragmentProgram.fromAsset(
          'packages/netra/shaders/netra_gradient.frag'));
      await tester.pumpWidget(MaterialApp(
        theme: NetraTheme.light,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: setting == 'less motion'),
          child: RepaintBoundary(
            key: key,
            child: const Material(child: NetraEmptyState(title: 'Nothing')),
          ),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final early = await pixels(tester);
      await tester.pump(const Duration(seconds: 3));
      final later = await pixels(tester);
      expect(early, isReduced ? later : isNot(later));

      // It ends by itself, so nothing runs while the page stays open.
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.takeException(), isNull);
    });
  }
}
