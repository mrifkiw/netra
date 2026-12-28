// Run with: flutter test benchmark/netra_benchmark.dart
//
// Prints timings, asserts nothing: numbers differ between machines, so compare
// two runs on the same one.
// ignore_for_file: avoid_print
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netra/netra.dart';

Netra _build({bool full = false}) => Netra(
      disableDebugConsoleLogs: true,
      networkCapture:
          full ? NetraNetworkCapture.full : NetraNetworkCapture.summary,
    );

/// About 150 kB of JSON, like a long list response.
final _body = {
  'items': [
    for (var i = 0; i < 1000; i++)
      {
        'id': i,
        'title': 'Item number $i with a normal title',
        'note': 'A longer line of text that a list endpoint could return, $i',
        'done': i.isEven,
      },
  ],
};

void _request(Netra netra) => netra.network(
      request: const NetworkRequestNetraEntry(
        method: 'GET',
        url: 'https://example.com/items?page=1',
        headers: {'accept': 'application/json'},
      ),
      response: NetworkResponseNetraEntry(
        statusCode: 200,
        headers: const {'content-type': 'application/json'},
        body: _body,
      ),
    );

/// Median time of one call, over [rounds] rounds of [times] calls.
double _micros(int times, void Function() run, {int rounds = 7}) {
  final results = <double>[];
  for (var r = 0; r < rounds; r++) {
    final watch = Stopwatch()..start();
    for (var i = 0; i < times; i++) {
      run();
    }
    results.add(watch.elapsedMicroseconds / times);
  }
  results.sort();
  return results[rounds ~/ 2];
}

void main() {
  test('writing', () {
    final full = _build();
    for (var i = 0; i < 2500; i++) {
      full.log('message $i');
    }
    print('log, full buffer:        '
        '${_micros(500, () => full.log('hello')).toStringAsFixed(1)} us');

    for (final capturesAll in [false, true]) {
      final network = _build(full: capturesAll);
      print('large response, ${capturesAll ? 'full:   ' : 'summary:'} '
          '${_micros(20, () => _request(network)).toStringAsFixed(1)} us');
    }
  });

  testWidgets('open console', (tester) async {
    final netra = _build(full: true);
    for (var i = 0; i < 2400; i++) {
      netra.log('message $i');
    }
    for (var i = 0; i < 50; i++) {
      _request(netra);
    }
    await tester.pumpWidget(MaterialApp(home: NetraDashboardScreen(netra)));
    await tester.pumpAndSettle();

    final results = <int>[];
    for (var i = 0; i < 15; i++) {
      final watch = Stopwatch()..start();
      for (var j = 0; j < 10; j++) {
        netra.log('burst $i $j');
      }
      await tester.pump();
      await tester.pump();
      results.add(watch.elapsedMicroseconds);
    }
    results.sort();
    print('10 logs + redraw:        ${results[7]} us');
  });
}
