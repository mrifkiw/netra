import 'package:netra/src/models/netra_type.dart';
import 'package:netra/src/store/netra_logs.dart';

/// All entries as text, oldest first.
String netraExport(NetraLogs logs) {
  final entries = logs.value.reversed.toList();
  final now = DateTime.now();
  final buffer = StringBuffer('NETRA EXPORT\n')
    ..writeln(
      '${now.year}-${_two(now.month)}-${_two(now.day)} '
      '${entries.first.timeFormatted} - ${entries.last.timeFormatted}',
    )
    ..writeln(
      '${entries.length} entries: '
      '${logs.count(NetraType.plain)} logs, '
      '${logs.count(NetraType.network)} requests, '
      '${logs.count(NetraType.database)} storage, '
      '${logs.count(NetraType.navigation)} navigation',
    );

  DateTime? previous;
  for (final entry in entries) {
    buffer.writeln();
    final gap =
        previous == null ? 0 : entry.date.difference(previous).inMinutes;
    if (gap >= 5) buffer.writeln('--- $gap min gap ---\n');
    buffer.writeln('[${entry.timeFormatted}] $entry');
    previous = entry.date;
  }
  return buffer.toString();
}

String _two(int value) => value.toString().padLeft(2, '0');
