import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_json_tree.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/netra.dart';

/// A titled piece of text, shown as a tree when it is a map or list.
class NetraSection {
  NetraSection(
    this.title,
    this.text, {
    this.value,
    this.isCode = false,
    this.isError = false,
  });

  final String title;

  /// Null: there is nothing.
  final String? text;

  /// What [text] was made from, when it can be a tree.
  final Object? value;
  final bool isCode;
  final bool isError;

  late final Object? _tree = netraTreeOf(value);

  /// [text] in pieces, so only what is on screen is laid out.
  late final List<String> _parts = _split(text!);

  /// With [showsText], a tree is shown as text. [onSwitch] changes that.
  List<Widget> slivers(
    BuildContext context,
    Netra instance, {
    required bool showsText,
    required VoidCallback onSwitch,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final strings = instance.strings;
    final tree = _tree;
    final body = theme.textTheme.bodyMedium!;
    final switchLabel = showsText ? strings.viewAsTree : strings.viewAsText;

    final header = Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: theme.textTheme.titleSmall),
          ),
        ),
        if (tree != null)
          // Large text needs the room for the title.
          if (netraIsLargeText(context))
            IconButton(
              tooltip: switchLabel,
              onPressed: onSwitch,
              icon: Icon(
                showsText ? NetraIcons.tree : NetraIcons.text,
              ),
            )
          else
            TextButton(
              onPressed: onSwitch,
              style: TextButton.styleFrom(
                minimumSize: netraButtonSize,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(switchLabel),
            ),
        if (text == null)
          const SizedBox(height: 48)
        else
          NetraCopyButton(
            instance: instance,
            tooltip: '${strings.copy}: $title',
            text: () => text!,
            size: 18,
          ),
      ],
    );

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 4, 0),
          child: isCode ? header : netraReadable(header),
        ),
      ),
      NetraFade(
        // The section too, as another one can take its place.
        trigger: (this, showsText),
        isSliver: true,
        child: tree != null && !showsText
            ? NetraJsonTree(tree, key: ValueKey(title), instance: instance)
            : SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: text == null
                    ? SliverToBoxAdapter(
                        child: Text(
                          strings.empty,
                          style: body.copyWith(color: colors.onSurfaceVariant),
                        ),
                      )
                    : SliverList.builder(
                        itemCount: _parts.length,
                        itemBuilder: (_, index) {
                          final part = Text(
                            _parts[index],
                            style: (isCode
                                    ? netraCode(theme)
                                    : body.copyWith(height: 1.45))
                                .copyWith(
                              color: isError ? colors.error : colors.onSurface,
                            ),
                          );
                          return isCode ? part : netraReadable(part);
                        },
                      ),
              ),
      ),
    ];
  }

  static List<String> _split(String text) {
    const lines = 30;
    const longest = 2000;

    final parts = <String>[];
    final part = <String>[];
    void close() {
      if (part.isNotEmpty) parts.add(part.join('\n'));
      part.clear();
    }

    for (var line in text.split('\n')) {
      if (line.length > longest) {
        close();
        for (; line.length > longest; line = line.substring(longest)) {
          parts.add(line.substring(0, longest));
        }
      }
      part.add(line);
      if (part.length == lines) close();
    }
    close();
    return parts;
  }
}
