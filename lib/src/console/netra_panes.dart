import 'dart:math';

import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/netra.dart';

/// A list with its details beside it where both fit, or only the list. Both
/// keep their state when that changes.
class NetraPanes extends StatelessWidget {
  const NetraPanes({
    Key? key,
    required this.list,
    required this.details,
  }) : super(key: key);

  final Widget list;
  final Widget details;

  /// Whether the panes around [context] show the details beside the list.
  static bool areTwo(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PaneScope>()!.areTwo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final areTwo = width / textScale >= 720 &&
              // Of the window, as a keyboard makes the space here smaller.
              MediaQuery.sizeOf(context).height >= 480;
          final listWidth =
              areTwo ? min(max(width * .38, 320.0), 420.0) : width;
          final isLtr = Directionality.of(context) == TextDirection.ltr;

          return _PaneScope(
            areTwo: areTwo,
            // The same shape in both layouts, so no state is lost.
            child: Stack(
              children: [
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: listWidth,
                  child: MediaQuery.removePadding(
                    context: context,
                    removeLeft: areTwo && !isLtr,
                    removeRight: areTwo && isLtr,
                    child: _group(list),
                  ),
                ),
                PositionedDirectional(
                  start: areTwo ? listWidth : 0,
                  end: 0,
                  top: 0,
                  bottom: 0,
                  child: Offstage(
                    offstage: !areTwo,
                    child: TickerMode(
                      enabled: areTwo,
                      child: ExcludeFocus(
                        excluding: !areTwo,
                        child: MediaQuery.removePadding(
                          context: context,
                          removeLeft: isLtr,
                          removeRight: !isLtr,
                          child: DecoratedBox(
                            position: DecorationPosition.foreground,
                            decoration: BoxDecoration(
                              border: BorderDirectional(
                                start: BorderSide(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outlineVariant,
                                ),
                              ),
                            ),
                            child: _group(details),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

  /// Keyboards and screen readers finish one pane before the next.
  static Widget _group(Widget pane) => Semantics(
        container: true,
        explicitChildNodes: true,
        child: FocusTraversalGroup(child: pane),
      );
}

class _PaneScope extends InheritedWidget {
  const _PaneScope({required this.areTwo, required super.child});

  final bool areTwo;

  @override
  bool updateShouldNotify(_PaneScope oldWidget) => areTwo != oldWidget.areTwo;
}

/// Details as a page of their own, or as the pane beside a list, where the
/// title and actions are a row at the top.
class NetraDetailsFrame extends StatelessWidget {
  const NetraDetailsFrame({
    Key? key,
    required this.instance,
    required this.isPane,
    required this.title,
    required this.actions,
    required this.body,
  }) : super(key: key);

  final Netra instance;
  final bool isPane;
  final Widget title;

  /// Given a context that can show snack bars, as is [body].
  final List<Widget> Function(BuildContext context) actions;
  final WidgetBuilder body;

  @override
  Widget build(BuildContext context) {
    if (!isPane) {
      return NetraShell(
        instance: instance,
        builder: (context) => Scaffold(
          appBar: AppBar(
            leading: const BackButton(),
            title: title,
            actions: actions(context),
          ),
          body: body(context),
        ),
      );
    }
    final theme = Theme.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: DefaultTextStyle.merge(
                    style: theme.textTheme.titleLarge!.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    child: title,
                  ),
                ),
              ),
              ...actions(context),
            ],
          ),
        ),
        Expanded(child: body(context)),
      ],
    );
  }
}

/// The details pane while nothing is chosen.
class NetraEmptyPane extends StatelessWidget {
  const NetraEmptyPane(this.text, {Key? key}) : super(key: key);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium!
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
