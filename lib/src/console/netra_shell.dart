import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:netra/src/console/netra_colors.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/netra_panes.dart';
import 'package:netra/src/console/netra_theme.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/console/ui/netra_sheet.dart';
import 'package:netra/src/netra.dart';

/// What every console screen stands on: Netra's own theme or the one passed
/// to it, and its own snack bars. It also works in an app without Material.
class NetraShell extends StatelessWidget {
  const NetraShell({
    Key? key,
    required this.instance,
    required this.builder,
  }) : super(key: key);

  final Netra instance;
  final WidgetBuilder builder;

  static ThemeData themeOf(BuildContext context, Netra instance) {
    final custom = instance.theme?.call(context);
    if (custom != null) return custom;
    return NetraTheme.of(
      _appThemeOf(context)?.brightness ??
          MediaQuery.platformBrightnessOf(context),
    );
  }

  /// Null in an app without Material.
  static ThemeData? _appThemeOf(BuildContext context) =>
      context.findAncestorWidgetOfExactType<Theme>() == null
          ? null
          : Theme.of(context);

  /// Gives an app's own screen in the console the app's theme, which may hold
  /// extensions that it needs. [context] is one outside the console.
  static Widget appContent(
    BuildContext context,
    Netra instance,
    Widget child,
  ) {
    final theme = instance.theme == null ? _appThemeOf(context) : null;
    if (theme == null) return child;
    return Theme(
      data: theme,
      child: Material(
        color: theme.scaffoldBackgroundColor,
        // Fills the page, also below a short screen.
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shell = Theme(
      data: themeOf(context, instance),
      child: ScaffoldMessenger(child: Builder(builder: builder)),
    );
    if (Localizations.of<MaterialLocalizations>(
            context, MaterialLocalizations) !=
        null) {
      return shell;
    }
    return Localizations.override(
      context: context,
      delegates: const [DefaultMaterialLocalizations.delegate],
      child: shell,
    );
  }
}

/// Copies [text] and says so.
void netraCopy(BuildContext context, Netra instance, String text) {
  NetraMotion.confirm(context);
  Clipboard.setData(ClipboardData(text: text));
  netraMessage(context, instance.strings.copied);
}

void netraMessage(
  BuildContext context,
  String text, {
  SnackBarAction? action,
}) {
  final hasRoom = MediaQuery.sizeOf(context).width >= 512;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        action: action,
        // A width works only when floating, which a custom theme may not be.
        width: hasRoom ? 480 : null,
        behavior: hasRoom ? SnackBarBehavior.floating : null,
        duration: Duration(seconds: action == null ? 2 : 6),
      ),
    );
}

/// Keeps facts and messages from becoming too wide to read.
Widget netraReadable(Widget child) => Align(
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: child,
      ),
    );

/// For numbers that change or line up.
const netraTabular = [FontFeature.tabularFigures()];

/// For JSON, headers and stack traces.
TextStyle netraCode(ThemeData theme) => theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurface,
      height: 1.45,
      fontSize: 12.5,
      fontFamily: 'monospace',
      fontFamilyFallback: const ['Menlo', 'Courier'],
    );

/// Whether text is so large that buttons have to do without their label.
bool netraIsLargeText(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) > 21;

/// A button size that no app theme can stretch: many set an infinite width,
/// which fails inside a row.
const netraButtonSize = Size(48, 48);

class NetraMenuItem {
  const NetraMenuItem(this.icon, this.label, this.onTap, {this.toneOf});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// The icon's colours. Null: the colour of the text.
  final NetraTone Function(BuildContext context)? toneOf;
}

/// Opens a sheet, or a menu at the button where there is room for two panes.
/// Its route has a name that is not logged, which
/// `PopupMenuButton` cannot give it.
class NetraMenuButton extends StatelessWidget {
  const NetraMenuButton({
    Key? key,
    required this.tooltip,
    required this.items,
    this.icon = NetraIcons.more,
    this.label,
  }) : super(key: key);

  final String tooltip;
  final IconData icon;

  /// Shown beside the icon. Null: only the icon.
  final String? label;

  /// Asked for when the menu opens.
  final List<NetraMenuItem> Function() items;

  @override
  Widget build(BuildContext context) => label == null
      ? IconButton(
          tooltip: tooltip,
          onPressed: () => _open(context),
          icon: Icon(icon),
        )
      : NetraPress(
          child: FilledButton.tonalIcon(
            onPressed: () => _open(context),
            style: FilledButton.styleFrom(
              minimumSize: netraButtonSize,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            icon: Icon(icon, size: 20),
            label: Text(label!),
          ),
        );

  /// The menu closes the keyboard, which would move the button away from it.
  static Future<void> _closeKeyboard(BuildContext context) async {
    final view = View.of(context);
    if (view.viewInsets.bottom == 0) return;
    FocusManager.instance.primaryFocus?.unfocus();
    // At most about half a second, for a keyboard that stays.
    for (var i = 0; i < 30 && view.viewInsets.bottom > 0; i++) {
      WidgetsBinding.instance.scheduleFrame();
      await WidgetsBinding.instance.endOfFrame;
    }
    // The layout follows one frame later.
    WidgetsBinding.instance.scheduleFrame();
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> _open(BuildContext context) async {
    if (!NetraPanes.haveRoom(context)) {
      final chosen = await showNetraSheet<NetraMenuItem>(
        context,
        routeName: '/netra_menu',
        title: tooltip,
        builder: (context) => Column(
          children: [
            for (final item in items())
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                leading:
                    Icon(item.icon, color: item.toneOf?.call(context).icon),
                title: Text(item.label),
                onTap: () => Navigator.of(context).pop(item),
              ),
          ],
        ),
      );
      chosen?.onTap();
      return;
    }
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    await _closeKeyboard(context);
    if (!context.mounted) return;
    final box = context.findRenderObject()! as RenderBox;
    final chosen = await showMenu<NetraMenuItem>(
      context: context,
      routeSettings: const RouteSettings(name: '/netra_menu'),
      position: RelativeRect.fromRect(
        box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
        Offset.zero & overlay.size,
      ),
      items: [
        for (final item in items())
          PopupMenuItem(
            value: item,
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 20,
                  color: item.toneOf?.call(context).icon,
                ),
                const SizedBox(width: 12),
                Flexible(child: Text(item.label)),
              ],
            ),
          ),
      ],
    );
    chosen?.onTap();
  }
}
