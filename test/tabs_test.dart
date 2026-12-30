import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netra/netra.dart';

/// Content with a state that can be lost.
class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => ListView(
        children: [
          TextButton(
            onPressed: () => setState(() => _count++),
            child: Text('pressed $_count'),
          ),
        ],
      );
}

void main() {
  Finder chip(String label) => find.widgetWithText(ChoiceChip, label);
  final search = find.byType(TextField);

  Netra build(List<NetraTab> tabs, {List<NetraTool> tools = const []}) =>
      Netra(tabs: tabs, tools: tools, disableDebugConsoleLogs: true);

  Future<void> pump(
    WidgetTester tester,
    Netra netra, {
    Size size = const Size(400, 800),
    ThemeData? theme,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: theme, home: NetraDashboardScreen(netra)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.ensureVisible(chip(label));
    await tester.tap(chip(label));
    await tester.pumpAndSettle();
  }

  NetraTab counter(String label) => NetraTab(
        label: label,
        icon: Icons.flag,
        builder: (_) => const _Counter(),
      );

  testWidgets('tabs show in the order of the app, which can leave some out',
      (tester) async {
    await pump(
      tester,
      build([counter('Flags'), NetraTab.network, counter('Cart')]),
    );
    final left = [
      for (final label in ['Flags', 'Network', 'Cart'])
        tester.getTopLeft(chip(label)).dx,
    ];
    expect(left, [...left]..sort());
    expect(find.byType(ChoiceChip), findsNWidgets(3));
    // The first one is open.
    expect(find.text('pressed 0'), findsOneWidget);
  });

  testWidgets('each keeps its own state, and is built only when chosen',
      (tester) async {
    var builds = 0;
    final netra = build([
      ...NetraTab.defaults,
      counter('Flags'),
      counter('Cart'),
      NetraTab(
        label: 'Later',
        icon: Icons.flag,
        builder: (_) {
          builds++;
          return const SizedBox();
        },
      ),
    ])
      ..log('hello');
    await pump(tester, netra);
    await choose(tester, 'Flags');
    await tester.tap(find.text('pressed 0'));
    await choose(tester, 'Cart');
    expect(find.text('pressed 0'), findsOneWidget);
    expect(find.text('pressed 1'), findsNothing);

    await choose(tester, 'All');
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('pressed 0'), findsNothing);
    await choose(tester, 'Flags');
    expect(find.text('pressed 1'), findsOneWidget);
    expect(builds, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tab of entries filters, counts and searches', (tester) async {
    final netra = build([
      NetraTab.all,
      NetraTab.entries(
        label: 'Payments',
        icon: Icons.payment,
        where: (entry) => entry is PlainNetraEntry && entry.source == 'pay',
        emptyTitle: 'No payments',
      ),
    ]);
    await pump(tester, netra);
    await choose(tester, 'Payments');
    expect(find.text('No payments'), findsOneWidget);

    netra
      ..log('other')
      ..log('paid', source: 'pay')
      ..log('refused', source: 'pay');
    await tester.pumpAndSettle();
    expect(chip('Payments 2'), findsOneWidget);
    expect(find.text('paid'), findsOneWidget);
    expect(find.text('other'), findsNothing);

    await tester.enterText(search, 'refu');
    await tester.pumpAndSettle();
    expect(find.text('refused'), findsOneWidget);
    expect(find.text('paid'), findsNothing);
  });

  testWidgets('the search returns with the entries, tools always stay',
      (tester) async {
    final netra = build(
      [NetraTab.all, counter('Flags')],
      tools: [
        NetraTool(
          label: 'Device',
          icon: Icons.phone,
          builder: (_) => const SizedBox(),
        ),
      ],
    )
      ..log('one')
      ..log('two');
    await pump(tester, netra);
    await tester.enterText(search, 'one');
    await tester.pumpAndSettle();
    await choose(tester, 'Flags');
    expect(search, findsNothing);
    expect(find.text('Tools').hitTestable(), findsOneWidget);
    await choose(tester, 'All');
    expect(find.text('one'), findsNWidgets(2));
    expect(find.text('two'), findsNothing);
  });

  testWidgets('a badge follows its number', (tester) async {
    final badge = ValueNotifier(0);
    addTearDown(badge.dispose);
    await pump(
      tester,
      build([
        NetraTab.all,
        NetraTab(
          label: 'Cart',
          icon: Icons.shopping_cart,
          badge: badge,
          builder: (_) => const SizedBox(),
        ),
      ]),
    );
    expect(chip('Cart'), findsOneWidget);
    badge.value = 3;
    await tester.pumpAndSettle();
    expect(chip('Cart 3'), findsOneWidget);
  });

  testWidgets('its content has the theme of the app', (tester) async {
    late ThemeData shown;
    await pump(
      tester,
      theme: ThemeData(primaryColor: Colors.pink),
      build([
        NetraTab(
          label: 'Mine',
          icon: Icons.flag,
          builder: (context) {
            shown = Theme.of(context);
            return const SizedBox();
          },
        ),
        NetraTab.all,
      ]),
    );
    expect(shown.primaryColor, Colors.pink);
  });

  testWidgets('on a tablet its content has the whole width', (tester) async {
    final netra = build([NetraTab.all, counter('Flags')])..log('hello');
    await pump(tester, netra, size: const Size(1000, 800));
    const hint = 'Choose an entry to see its details';
    expect(find.text(hint), findsOneWidget);
    await choose(tester, 'Flags');
    expect(find.text(hint), findsNothing);
    expect(tester.getSize(find.byType(_Counter)).width, 1000);
    await choose(tester, 'All');
    expect(find.text(hint), findsOneWidget);
  });

  testWidgets('a single tab needs no chips', (tester) async {
    await pump(tester, build([NetraTab.problems]));
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('No problems'), findsOneWidget);
  });
}
