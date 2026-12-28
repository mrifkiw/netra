import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/extensions/object_extensions.dart';
import 'package:netra/src/netra.dart';

/// [value] as a map or list with something in it, also when it is text that
/// contains one. Null: there is nothing to show as a tree.
Object? netraTreeOf(Object? value) {
  var result = value;
  if (result is String) {
    final text = result.trimLeft();
    if (!text.startsWith('{') && !text.startsWith('[')) return null;
    try {
      result = jsonDecode(text);
    } catch (_) {
      return null;
    }
  }
  final hasChildren =
      result is Map && result.isNotEmpty || result is List && result.isNotEmpty;
  return hasChildren ? result : null;
}

/// A sliver that shows a map or list one level at a time. Tap a map or list to
/// open it and a value to copy it; a long press copies any row.
class NetraJsonTree extends StatefulWidget {
  const NetraJsonTree(
    this.value, {
    Key? key,
    required this.instance,
  }) : super(key: key);

  /// From [netraTreeOf].
  final Object value;
  final Netra instance;

  @override
  State<NetraJsonTree> createState() => _NetraJsonTreeState();
}

class _NetraJsonTreeState extends State<NetraJsonTree> {
  /// The paths of open rows, so they stay open when the value is read again.
  final _open = <String>{};

  /// Only the rows inside open ones.
  late List<_Row> _rows;

  @override
  void initState() {
    super.initState();
    _update();
  }

  @override
  void didUpdateWidget(NetraJsonTree oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.value, widget.value)) _update();
  }

  void _update() {
    _rows = [];
    _addChildren(widget.value, '', 0);
  }

  void _addChildren(Object? parent, String path, int depth) {
    void add(String name, Object? value) {
      final row = _Row(name, value, '$path\u0000$name', depth);
      _rows.add(row);
      if (row.size > 0 && _open.contains(row.path)) {
        _addChildren(value, row.path, depth + 1);
      }
    }

    if (parent is Map) {
      parent.forEach((key, value) => add('$key', value));
    } else if (parent is List) {
      for (var i = 0; i < parent.length; i++) {
        add('$i', parent[i]);
      }
    }
  }

  void _toggle(_Row row) => setState(() {
        if (!_open.remove(row.path)) _open.add(row.path);
        _update();
      });

  @override
  Widget build(BuildContext context) => SliverList.builder(
        itemCount: _rows.length,
        itemBuilder: (context, index) => _build(context, _rows[index]),
      );

  Widget _build(BuildContext context, _Row row) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final style = netraCode(theme);
    final isOpen = _open.contains(row.path);
    final canOpen = row.size > 0;
    void copy() => netraCopy(context, widget.instance, row.copyText);

    // The page selects text on a long press, which copies a row here.
    return SelectionContainer.disabled(
      // Its arrow must not turn when another row takes its place.
      key: ValueKey(row.path),
      child: Semantics(
        button: true,
        expanded: canOpen ? isOpen : null,
        child: InkWell(
          onTap: canOpen ? () => _toggle(row) : copy,
          onLongPress: copy,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                // Deep rows stop moving in, to leave room for their text.
                12.0 + 16 * (row.depth > 5 ? 5 : row.depth),
                8,
                16,
                8,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: canOpen
                        ? AnimatedRotation(
                            // The arrow points the other way in right-to-left.
                            turns: !isOpen
                                ? 0
                                : Directionality.of(context) ==
                                        TextDirection.ltr
                                    ? .25
                                    : -.25,
                            duration:
                                NetraMotion.of(context, NetraMotion.quick),
                            curve: NetraMotion.curve,
                            child: Icon(
                              NetraIcons.next,
                              size: 20,
                              color: colors.onSurfaceVariant,
                            ),
                          )
                        : null,
                  ),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${row.name}: ',
                            style: TextStyle(color: colors.onSurfaceVariant),
                          ),
                          TextSpan(
                            text: row.label,
                            style: canOpen
                                ? TextStyle(color: colors.onSurfaceVariant)
                                : null,
                          ),
                        ],
                      ),
                      style: style.copyWith(height: 24 / 12.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row {
  _Row(this.name, this.value, this.path, this.depth);

  final String name;
  final Object? value;
  final String path;
  final int depth;

  /// How many children it has.
  int get size {
    final value = this.value;
    if (value is Map) return value.length;
    if (value is List) return value.length;
    return 0;
  }

  String get label {
    final value = this.value;
    if (value is Map) return '{${size == 0 ? '' : size}}';
    if (value is List) return '[${size == 0 ? '' : size}]';
    if (value is! String) return '$value';
    // The text view shows the rest.
    return value.length > 500 ? '"${value.substring(0, 500)}…' : '"$value"';
  }

  String get copyText {
    final value = this.value;
    return value is String ? value : value.prettyJson;
  }
}
