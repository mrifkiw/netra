import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_icon_seat.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/netra_theme.dart';

/// A name and its value, or one under the other where there is little room.
/// With a [status] the value stands on a pill.
class NetraInfoRow extends StatelessWidget {
  const NetraInfoRow(this.name, this.value, {Key? key, this.status})
      : super(key: key);

  final String name;
  final String value;
  final NetraIcon? status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final status = this.status;
    final nameText = Text(
      name,
      style:
          theme.textTheme.bodyMedium!.copyWith(color: colors.onSurfaceVariant),
    );

    Widget valueText(TextAlign align) => status != null
        ? NetraStatusPill(status, value)
        : Text(
            value,
            textAlign: align,
            style: theme.textTheme.bodyMedium!.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
              fontFeatures: netraTabular,
            ),
          );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final letter = MediaQuery.textScalerOf(context).scale(16);
          if (constraints.maxWidth / letter <= 16) {
            return SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [nameText, valueText(TextAlign.start)],
              ),
            );
          }
          return Row(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
                child: nameText,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: valueText(TextAlign.end),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A status in its own colour, always with its icon and words.
class NetraStatusPill extends StatelessWidget {
  const NetraStatusPill(this.icon, this.label, {Key? key}) : super(key: key);

  final NetraIcon icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tone = icon.toneOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tone.seat,
        borderRadius: NetraRadius.control,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon.widget(size: 20, color: tone.icon),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                      color: tone.icon,
                      fontWeight: FontWeight.w600,
                      fontFeatures: netraTabular,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
