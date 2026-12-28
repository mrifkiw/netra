import 'package:dio/dio.dart';

/// Hides secrets before Netra stores anything, so the console, search, copy,
/// cURL and export never see them.
///
/// Matching ignores case, `_`, `-` and spaces: `accessToken`, `access_token`
/// and `Access-Token` are the same key.
///
/// It recognises secrets by key name and by shape. It cannot know that a
/// plain sentence holds personal data, so add your own [keys] and [patterns].
class NetraRedactor {
  /// Hides [defaultKeywords], [defaultKeys], and anything you add.
  NetraRedactor({
    Iterable<String> keys = const [],
    this.patterns = const [],
    this.replacement = '[redacted]',
  })  : _enabled = true,
        _keys = {
          ...defaultKeys,
          ...keys.map(_normalize).where((key) => key.isNotEmpty),
        };

  /// Stores everything as it is. Only for builds where no real data is used.
  NetraRedactor.none()
      : _enabled = false,
        _keys = const {},
        patterns = const [],
        replacement = '';

  /// A key is sensitive when it contains one of these.
  static const defaultKeywords = [
    'password',
    'passwd',
    'passphrase',
    'token',
    'secret',
    'authorization',
    'cookie',
    'apikey',
    'credential',
    'privatekey',
    'sessionid',
  ];

  /// A key is sensitive when it equals one of these. They are too short to
  /// look for inside other words.
  static const defaultKeys = {'pin', 'otp', 'cvv', 'cvc', 'pwd', 'ssn', 'jwt'};

  final bool _enabled;
  final Set<String> _keys;

  /// Extra text to hide wherever it appears, such as an ID number format.
  final List<RegExp> patterns;

  /// What a hidden value is replaced with.
  final String replacement;

  static final _separators = RegExp(r'[_\-\s]');

  static String _normalize(String key) =>
      key.toLowerCase().replaceAll(_separators, '');

  /// Whether values stored under [key] are hidden.
  bool isSensitive(String key) {
    if (!_enabled) return false;
    // Lists repeat the same few keys, so remember the answers. Data can also
    // use ids as keys; the limit keeps those from piling up.
    final known = _known[key];
    if (known != null) return known;
    if (_known.length >= 1000) _known.clear();
    final name = _normalize(key);
    return _known[key] =
        _keys.contains(name) || defaultKeywords.any(name.contains);
  }

  final _known = <String, bool>{};

  // These values may hold spaces, commas and quotes, so hide all of it: up to
  // the closing quote in JSON, otherwise the rest of the line.
  static final _headerLine = RegExp(
    r'''((?:authorization|cookie)(?:\\?["']\s?:\s?\\?["']|\s?[:=]\s?))'''
    r'''((?<=["'])(?:\\.|[^"'\\\r\n])+|(?<!["'])[^\r\n]+)''',
    caseSensitive: false,
  );

  static final _bearer = RegExp(
    r'\b(bearer\s)[\w.~+/=\-]{8,}',
    caseSensitive: false,
  );

  static final _bearerWord = RegExp('bearer', caseSensitive: false);

  static final _jwt = RegExp(r'\beyJ[\w\-]{8,}(?:\.[\w\-]*){0,2}');

  /// `key: value`, `key=value` and `"key":"value"` inside a longer text.
  ///
  /// It starts at the sensitive word and every repeat is bounded or cannot
  /// backtrack into another, so long input stays linear.
  late final RegExp _assignment = RegExp(
    '('
    '(?:${defaultKeywords.map(_flexible).join('|')})[\\w\\-]{0,32}'
    '|(?<![A-Za-z0-9])(?:${_keys.map(_flexible).join('|')})(?![A-Za-z0-9])'
    ')'
    r'''(\\?["']?\s?[:=]\s?)'''
    r'''("(?:[^"\\]|\\.)*"?|'[^']*'?|\[[^\]]*\]?|\{[^}]*\}?|[^,;&}\])\r\n]+)''',
    caseSensitive: false,
  );

  /// Lets `apikey` match `api_key`, `api-key` and `api key` too.
  static String _flexible(String key) =>
      key.split('').map(RegExp.escape).join(r'[_\- ]?');

  /// [input] with the secrets inside it hidden.
  String text(String input) {
    if (!_enabled || input.isEmpty) return input;
    var result = input;
    // Most messages have no assignment in them, so skip the costly search.
    if (result.contains(':') || result.contains('=')) {
      result = result
          .replaceAllMapped(_headerLine, (m) => '${m[1]}$replacement')
          .replaceAllMapped(_assignment, (m) => '${m[1]}${m[2]}$replacement');
    }
    if (_bearerWord.hasMatch(result)) {
      result = result.replaceAllMapped(_bearer, (m) => '${m[1]}$replacement');
    }
    if (result.contains('eyJ')) result = result.replaceAll(_jwt, replacement);
    return patterns.isEmpty ? result : _applyPatterns(result);
  }

  String _applyPatterns(String input) {
    var result = input;
    for (final pattern in patterns) {
      result = result.replaceAll(pattern, replacement);
    }
    return result;
  }

  static final _userInfo = RegExp(r'(://)[^/?#@]*@');

  /// [input] with sign-in details and sensitive query values hidden. Without
  /// [keepQuery], everything after the path is dropped.
  String url(String input, {bool keepQuery = true}) {
    final end = input.indexOf(RegExp('[?#]'));
    var path = end < 0 ? input : input.substring(0, end);
    if (_enabled) path = path.replaceFirst(_userInfo, '://');
    if (end < 0 || !keepQuery) return _clean(path);

    final query = input.substring(end).splitMapJoin(
      RegExp('[?#&;]'),
      onNonMatch: (pair) {
        final equals = pair.indexOf('=');
        if (equals < 0) return pair;
        final key = pair.substring(0, equals);
        return isSensitive(_decode(key)) ? '$key=$replacement' : pair;
      },
    );
    return _clean('$path$query');
  }

  String _clean(String url) =>
      _enabled ? _applyPatterns(url.replaceAll(_jwt, replacement)) : url;

  static String _decode(String input) {
    try {
      return Uri.decodeQueryComponent(input);
    } catch (_) {
      return input;
    }
  }

  /// A plain copy of [input] with the secrets hidden: only maps, lists,
  /// strings, numbers, booleans and null, so it can always become JSON.
  ///
  /// Pass the [key] it was stored under, if any. The copy stops after about
  /// [maxLength] characters.
  Object? value(Object? input, {String? key, int maxLength = 100000}) {
    if (key != null && input != null && isSensitive(key)) return replacement;
    return _Copier(this, maxLength).copy(input, 0);
  }

  /// [input] cut to [maxLength] and with the secrets hidden.
  String limitedText(String input, int maxLength) {
    if (input.length <= maxLength) return text(input);
    return '${text(input.substring(0, maxLength))}… [truncated]';
  }
}

class _Copier {
  _Copier(this.redactor, this.left);

  static const _maxDepth = 32;
  static const _truncated = '… [truncated]';

  final NetraRedactor redactor;

  /// Characters that may still be copied.
  int left;

  Object? copy(Object? input, int depth) {
    if (input == null || input is bool) return input;
    if (input is num) {
      left -= 8;
      // NaN and infinity are not valid JSON.
      return input.isFinite ? input : '$input';
    }
    if (left <= 0 || depth > _maxDepth) return _truncated;
    if (input is String) return _string(input);
    if (input is Map) return _entries(input.entries, depth);
    if (input is FormData) {
      return _entries([
        ...input.fields,
        for (final file in input.files)
          MapEntry(file.key, file.value.filename ?? 'file'),
      ], depth);
    }
    if (input is List<int> && input.length > 64) {
      return '<${input.length} bytes>';
    }
    if (input is Iterable) {
      final result = <Object?>[];
      for (final item in input) {
        if (left <= 0) {
          result.add(_truncated);
          break;
        }
        left -= 2;
        result.add(copy(item, depth + 1));
      }
      return result;
    }
    if (input is Stream) return '<stream>';
    return _string('$input');
  }

  Map<String, Object?> _entries(
    Iterable<MapEntry<Object?, Object?>> entries,
    int depth,
  ) {
    final result = <String, Object?>{};
    for (final entry in entries) {
      if (left <= 0) {
        result['…'] = _truncated;
        break;
      }
      final key = '${entry.key}';
      left -= key.length + 4;
      final value = entry.value != null && redactor.isSensitive(key)
          ? redactor.replacement
          : copy(entry.value, depth + 1);
      // Form data may repeat a key.
      final existing = result[key];
      result[key] = !result.containsKey(key)
          ? value
          : [if (existing is List) ...existing else existing, value];
    }
    return result;
  }

  String _string(String input) {
    final result = redactor.limitedText(input, left);
    left -= input.length;
    return result;
  }
}
