import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_theme.dart';

/// Rows together on one card, with lines between them.
class NetraListGroup extends StatelessWidget {
  const NetraListGroup({Key? key, required this.children}) : super(key: key);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
        color: Theme.of(context).cardColor,
        borderRadius: NetraRadius.card,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              child,
            ],
          ],
        ),
      );
}
