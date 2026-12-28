import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_gradients.dart';
import 'package:netra/src/console/netra_theme.dart';

/// Says why there is nothing to see here. It scrolls when it does not fit.
class NetraEmptyState extends StatelessWidget {
  const NetraEmptyState({
    Key? key,
    required this.title,
    this.body,
    this.seat,
    this.action,
  }) : super(key: key);

  final String title;
  final String? body;

  /// Above the title, such as a `NetraIconSeat`.
  final Widget? seat;

  /// Below the panel, because a button does not go on a gradient.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gradient = NetraGradients.of(context)?.empty;
    final texts = Column(
      children: [
        if (seat != null) ...[seat!, const SizedBox(height: 16)],
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium!
              .copyWith(color: gradient?.foreground),
        ),
        if (body != null) ...[
          const SizedBox(height: 8),
          Text(
            body!,
            textAlign: TextAlign.center,
            style: NetraTexts.casualOf(context).copyWith(
              color: gradient?.foreground ?? theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (gradient == null)
                Padding(padding: const EdgeInsets.all(16), child: texts)
              else
                NetraGradientBox(
                  gradient,
                  isMoving: true,
                  borderRadius: NetraRadius.card,
                  padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
                  child: texts,
                ),
              if (action != null) ...[
                const SizedBox(height: 16),
                Center(child: action),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
