import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/ui/netra_bar.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/console/ui/netra_list_group.dart';
import 'package:netra/src/console/ui/netra_sheet.dart';
import 'package:netra/src/models/netra_environment.dart';
import 'package:netra/src/models/netra_level.dart';
import 'package:netra/src/netra.dart';

/// The environments of the app. Tapping another one asks, then switches.
class NetraEnvironmentsScreen extends StatefulWidget {
  const NetraEnvironmentsScreen(
    this.environments, {
    Key? key,
    required this.instance,
  }) : super(key: key);

  final NetraEnvironments environments;
  final Netra instance;

  @override
  State<NetraEnvironmentsScreen> createState() =>
      _NetraEnvironmentsScreenState();
}

class _NetraEnvironmentsScreenState extends State<NetraEnvironmentsScreen> {
  /// The one the app is switching to.
  NetraEnvironment? _next;
  String? _error;

  Future<void> _change(BuildContext context, NetraEnvironment next) async {
    final instance = widget.instance;
    final strings = instance.strings;
    final from = widget.environments.current();
    if (_next != null || next.name == from) return;

    final isSure = await netraConfirm(
      context,
      routeName: '/netra_environment_confirm',
      title: strings.switchTitle(next.name),
      body: strings.switchBody,
      confirm: strings.switchAction,
      cancel: strings.cancel,
    );
    if (!isSure || !mounted || _next != null) return;

    setState(() {
      _next = next;
      _error = null;
    });
    String? error;
    try {
      await widget.environments.onChange(next);
      instance.log('${strings.environment}: $from → ${next.name}');
    } catch (e, stackTrace) {
      error = instance.redactor.limitedText('$e', instance.maxContentLength);
      instance.log(
        '${strings.notSwitched(next.name)} $error',
        level: NetraLevel.error,
        stackTrace: stackTrace,
      );
    }
    // The app may have started over.
    if (!mounted) return;
    setState(() {
      _next = null;
      _error =
          error == null ? null : '${strings.notSwitched(next.name)} $error';
    });
    if (error == null && context.mounted) {
      netraMessage(context, strings.switched(next.name));
    }
  }

  @override
  Widget build(BuildContext context) => NetraShell(
        instance: widget.instance,
        builder: (context) {
          final theme = Theme.of(context);
          final current = widget.environments.current();
          return Scaffold(
            appBar: NetraBar(
              title: Text(widget.instance.strings.environment),
            ),
            body: SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  NetraListGroup(
                    children: [
                      for (final environment in widget.environments.all)
                        _row(
                          context,
                          environment,
                          isCurrent: environment.name == current,
                        ),
                    ],
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Semantics(
                        liveRegion: true,
                        child: netraReadable(
                          Text(
                            _error!,
                            style: theme.textTheme.bodyMedium!
                                .copyWith(color: theme.colorScheme.error),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );

  Widget _row(
    BuildContext context,
    NetraEnvironment environment, {
    required bool isCurrent,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final details = environment.details;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isCurrent,
      child: ListTile(
        leading: identical(_next, environment)
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : Icon(
                isCurrent ? NetraIcons.radioOn : NetraIcons.radioOff,
                color: isCurrent ? colors.primary : colors.onSurfaceVariant,
              ),
        title: Text(environment.name),
        subtitle: details == null
            ? null
            : Text(
                details,
                style: details.contains('://')
                    ? netraCode(theme).copyWith(color: colors.onSurfaceVariant)
                    : null,
              ),
        enabled: _next == null,
        onTap: () => _change(context, environment),
      ),
    );
  }
}
