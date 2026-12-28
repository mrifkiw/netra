import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/netra_theme.dart';

/// One choice out of a few, as boxes of equal width. They stack when the
/// words do not fit side by side.
class NetraSegments<T> extends StatelessWidget {
  const NetraSegments({
    Key? key,
    required this.options,
    required this.selected,
    required this.onSelected,
  }) : super(key: key);

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final letter = MediaQuery.textScalerOf(context).scale(16);
          final boxes = [
            for (final (value, label) in options) _box(context, value, label),
          ];
          if (constraints.maxWidth / letter < options.length * 6) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, box) in boxes.indexed) ...[
                  if (index > 0) const SizedBox(height: 8),
                  box,
                ],
              ],
            );
          }
          return Row(
            children: [
              for (final (index, box) in boxes.indexed) ...[
                if (index > 0) const SizedBox(width: 8),
                Expanded(child: box),
              ],
            ],
          );
        },
      );

  Widget _box(BuildContext context, T value, String label) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isSelected = value == selected;
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      child: AnimatedContainer(
        duration: NetraMotion.of(context, NetraMotion.select),
        curve: NetraMotion.curve,
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : colors.primary.withAlpha(0),
          borderRadius: NetraRadius.control,
          border: Border.all(
            color: isSelected ? colors.primary : colors.outline,
            width: 1.5,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: NetraRadius.control,
            onTap: () => onSelected(value),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Center(
                  heightFactor: 1,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge!.copyWith(
                      color: isSelected ? colors.onPrimary : colors.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
