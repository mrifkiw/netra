import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:netra/src/console/netra_gradients.dart';

/// The bar at the top of a page, with round buttons. An app's own theme keeps
/// its own bar and buttons.
class NetraBar extends StatelessWidget implements PreferredSizeWidget {
  const NetraBar({
    Key? key,
    this.title,
    this.actions = const [],
    this.gradient,
  }) : super(key: key);

  final Widget? title;
  final List<Widget> actions;

  /// Behind the whole bar, where the theme has gradients.
  final NetraGradient? gradient;

  static const _height = 68.0;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gradient = this.gradient;
    final onGradient = gradient?.foregroundOf(context);
    final bar = AppBar(
      toolbarHeight: _height,
      leadingWidth: 72,
      leading: const Padding(
        padding: EdgeInsetsDirectional.only(start: 12, end: 12),
        child: Center(child: BackButton()),
      ),
      titleSpacing: 0,
      title: title,
      flexibleSpace: gradient == null
          ? null
          // The buttons lie on the highlight, so it is weak here.
          : NetraGradientBox(gradient, highlightAlpha: 63, highlightRadius: 2),
      foregroundColor: onGradient,
      titleTextStyle:
          theme.appBarTheme.titleTextStyle?.copyWith(color: onGradient),
      systemOverlayStyle: onGradient == null ? null : netraLightStatusBar,
      actions: [
        for (final action in actions)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: Center(child: action),
          ),
        const SizedBox(width: 12),
      ],
    );
    if (NetraGradients.of(context) == null) return bar;
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: IconButton.styleFrom(
          backgroundColor: onGradient?.withAlpha(31) ?? theme.cardColor,
          shape: const CircleBorder(),
          fixedSize: const Size.square(48),
        ),
      ),
      child: bar,
    );
  }
}

/// White status bar icons, for a dark bar.
const netraLightStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);
