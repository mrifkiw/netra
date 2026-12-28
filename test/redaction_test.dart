import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:netra/netra.dart';

void main() {
  final redactor = NetraRedactor();
  // Fake values: none of them may survive.
  const secret = 'S3CRET';

  group('text', () {
    for (final input in [
      'password: S3CRET',
      'password=S3CRET',
      '{"password":"S3CRET"}',
      '{"password": "two S3CRET words"}',
      '{password: two S3CRET words, id: 1}',
      r'{\"access_token\":\"S3CRET\"}',
      'accessToken: S3CRET',
      'Authorization: Basic S3CRET',
      'Authorization: Digest user="a", response="S3CRET"',
      r'{"authorization":"Digest user=\"a\", response=\"S3CRET\""}',
      'Cookie: a=1; session=S3CRET',
      'set-cookie: a=1; b=S3CRET',
      'sent Bearer S3CRETabcdef',
      'got eyJS3CRETabc.S3CRETdef.S3CRETghi',
      'got eyJS3CRETabc.S3CRETdef',
      'tokens: [a, S3CRET]',
      '{"pin":"S3CRET"}',
      'api_key=S3CRET',
      'api-key: S3CRET',
      'refresh_token_v2=S3CRET',
    ]) {
      test(input, () => expect(redactor.text(input), isNot(contains(secret))));
    }

    test('leaves normal messages alone', () {
      for (final input in [
        'Button clicked',
        'Loaded 20 items: ok',
        'shipping=fast, spinner: on',
        'Time 10:04:07',
      ]) {
        expect(redactor.text(input), input);
      }
    });

    test('stays fast on long input without spaces', () {
      final watch = Stopwatch()..start();
      redactor.text('a: ${'x' * 100000}');
      redactor.text('a: ${'token' * 20000}');
      redactor.text('a: ${'"password":"' * 8000}');
      expect(watch.elapsedMilliseconds, lessThan(2000));
    });
  });

  test('url hides sign-in details and sensitive query values', () {
    final result = redactor.url(
      'https://me:S3CRET@example.com/a?page=2&access_token=S3CRET#id_token=S3CRET',
    );
    expect(result, isNot(contains(secret)));
    expect(result, contains('example.com/a?page=2'));
    expect(redactor.url('https://example.com/a?q=1', keepQuery: false),
        'https://example.com/a');
  });

  group('value', () {
    test('hides nested keys and always gives valid JSON', () {
      final result = redactor.value({
        'user': {
          'id': 7,
          'newPassword': secret,
          'tokens': [secret],
        },
        1: DateTime(2026),
        'nan': double.nan,
        'text': 'token=$secret',
      });
      expect(jsonEncode(result), isNot(contains(secret)));
      expect((result! as Map)['user'], containsPair('id', 7));
    });

    test('hides form fields and describes bytes and files', () {
      final form = FormData.fromMap({
        'password': secret,
        'photo': MultipartFile.fromBytes([1, 2], filename: 'a.jpg'),
      });
      expect(redactor.value(form), {
        'password': '[redacted]',
        'photo': 'a.jpg',
      });
      expect(redactor.value(List.filled(5000, 1)), '<5000 bytes>');
    });

    test('is a copy, limited in size, and survives loops', () {
      final loop = <String, Object?>{};
      loop['self'] = loop;
      expect(redactor.value(loop), isA<Map<String, Object?>>());

      final big = redactor.value(List.filled(100000, 'x' * 10));
      expect(jsonEncode(big).length, lessThan(200000));
    });

    test('hides a secret cut by the size limit', () {
      final result = redactor.limitedText('{"token":"$secret and more"}', 14);
      expect(result, isNot(contains('S3')));
    });
  });

  test('own keys and patterns', () {
    final own = NetraRedactor(
      keys: ['national_id', ''],
      patterns: [RegExp(r'\b\d{16}\b')],
    );
    expect(own.value({'nationalId': secret, 'name': 'A'}),
        {'nationalId': '[redacted]', 'name': 'A'});
    expect(own.text('id 1234567890123456'), 'id [redacted]');
    expect(own.url('https://a.com/u/1234567890123456'),
        'https://a.com/u/[redacted]');
  });

  test('none() keeps everything', () {
    expect(NetraRedactor.none().value({'token': 'a'}), {'token': 'a'});
  });
}
