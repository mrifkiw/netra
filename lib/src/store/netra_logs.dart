import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_type.dart';

/// The latest entries of a console, up to [capacity]. When it is full, the
/// oldest entry makes room for a new one.
///
/// Listeners hear about changes at most once per frame, and never while
/// widgets are being built, so logging from a build method is safe.
class NetraLogs extends ChangeNotifier
    implements ValueListenable<List<NetraEntry>> {
  NetraLogs(this.capacity) : assert(capacity > 0);

  final int capacity;

  /// Oldest first, so adding and dropping are cheap.
  final _entries = ListQueue<NetraEntry>();
  final _counts = List<int>.filled(NetraType.values.length, 0);

  List<NetraEntry>? _snapshot;
  bool _notifyScheduled = false;
  bool _disposed = false;

  /// The entries, newest first. The list does not change afterwards; it is
  /// built only when read.
  @override
  List<NetraEntry> get value => _snapshot ??= List.unmodifiable(
        _entries.toList(growable: false).reversed,
      );

  int get length => _entries.length;

  /// How many entries there are of [type], without going through them.
  int count(NetraType type) => _counts[type.index];

  void add(NetraEntry entry) {
    if (_entries.length >= capacity) {
      _counts[_entries.removeFirst().type.index]--;
    }
    _entries.addLast(entry);
    _counts[entry.type.index]++;
    _changed();
  }

  void clear() {
    if (_entries.isEmpty) return;
    _entries.clear();
    _counts.fillRange(0, _counts.length, 0);
    _changed();
  }

  void _changed() {
    _snapshot = null;
    if (_notifyScheduled || !hasListeners) return;
    _notifyScheduled = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _notifyScheduled = false;
        if (!_disposed) notifyListeners();
      })
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
