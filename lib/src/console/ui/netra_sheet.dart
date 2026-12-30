import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/ui/netra_icons.dart';

/// Opens a sheet from the bottom with a [title] and a close button. The
/// [actions] stay in place while the content scrolls. [routeName] is one that
/// Netra does not log.
///
/// Not a Material bottom sheet, which fails in an app without Material.
Future<T?> showNetraSheet<T>(
  BuildContext context, {
  required String routeName,
  required String title,
  required WidgetBuilder builder,
  List<Widget> Function(BuildContext context)? actions,
}) {
  final close = MaterialLocalizations.of(context).closeButtonTooltip;
  final themes = InheritedTheme.capture(
    from: context,
    to: Navigator.of(context).context,
  );
  return showGeneralDialog<T>(
    context: context,
    useRootNavigator: false,
    routeSettings: RouteSettings(name: routeName),
    barrierDismissible: true,
    barrierLabel: close,
    // The same in light and dark.
    barrierColor: const Color(0x8C081830),
    transitionDuration: NetraMotion.of(context, NetraMotion.sheet),
    transitionBuilder: (_, animation, __, child) => SlideTransition(
      position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
        CurvedAnimation(
          parent: animation,
          curve: NetraMotion.curve,
          reverseCurve: Curves.easeIn,
        ),
      ),
      child: child,
    ),
    pageBuilder: (context, _, __) => themes.wrap(
      Builder(builder: (context) {
        final theme = Theme.of(context);
        // Without the white icons of the bar that opened it.
        return IconTheme(
          data: theme.iconTheme,
          child: IconButtonTheme(
            data: theme.iconButtonTheme,
            child: _Sheet(
              title: title,
              close: close,
              actions: actions,
              child: Builder(builder: builder),
            ),
          ),
        );
      }),
    ),
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.title,
    required this.close,
    required this.actions,
    required this.child,
  });

  final String title;

  /// The name of the close button.
  final String close;
  final List<Widget> Function(BuildContext context)? actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(
          top: 24,
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: title,
              child: Material(
                color: theme.colorScheme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                clipBehavior: Clip.antiAlias,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _header(context, theme),
                        const SizedBox(height: 8),
                        Flexible(child: SingleChildScrollView(child: child)),
                        if (actions != null) _actions(context),
                      ],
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

  Widget _header(BuildContext context, ThemeData theme) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 20, end: 12),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: theme.textTheme.titleLarge),
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              tooltip: close,
              style: IconButton.styleFrom(
                backgroundColor: theme.cardColor,
                fixedSize: const Size.square(48),
              ),
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(NetraIcons.close, size: 20),
            ),
          ],
        ),
      );

  Widget _actions(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, action) in actions!(context).indexed) ...[
              if (index > 0) const SizedBox(height: 12),
              action,
            ],
          ],
        ),
      );
}

/// Asks before something is done. True only when it was agreed to.
Future<bool> netraConfirm(
  BuildContext context, {
  required String routeName,
  required String title,
  required String body,
  required String confirm,
  required String cancel,
}) async {
  const size = Size(48, 52);
  final isSure = await showNetraSheet<bool>(
    context,
    routeName: routeName,
    title: title,
    builder: (context) {
      final theme = Theme.of(context);
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          body,
          style: theme.textTheme.bodyLarge!
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    },
    actions: (context) => [
      NetraPress(
        child: FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(minimumSize: size),
          child: Text(confirm),
        ),
      ),
      NetraPress(
        child: FilledButton.tonal(
          onPressed: () => Navigator.of(context).pop(false),
          style: FilledButton.styleFrom(minimumSize: size),
          child: Text(cancel),
        ),
      ),
    ],
  );
  return isSure ?? false;
}
