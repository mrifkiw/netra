import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_shell.dart';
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

    final isSure = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      routeSettings: const RouteSettings(name: '/netra_environment_confirm'),
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text(strings.switchTitle(next.name)),
        content: Text(strings.switchBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            style: TextButton.styleFrom(minimumSize: netraButtonSize),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(minimumSize: netraButtonSize),
            child: Text(strings.switchAction),
          ),
        ],
      ),
    );
    if (isSure != true || !mounted || _next != null) return;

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
            appBar: AppBar(
              leading: const BackButton(),
              title: Text(widget.instance.strings.environment),
            ),
            body: SafeArea(
              top: false,
              child: ListView(
                children: [
                  for (final environment in widget.environments.all)
                    _row(
                      context,
                      environment,
                      isCurrent: environment.name == current,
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
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isCurrent,
      child: ListTile(
        minVerticalPadding: 12,
        leading: identical(_next, environment)
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : Icon(
                isCurrent
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isCurrent ? colors.primary : colors.onSurfaceVariant,
              ),
        title: Text(environment.name),
        subtitle:
            environment.details == null ? null : Text(environment.details!),
        enabled: _next == null,
        onTap: () => _change(context, environment),
      ),
    );
  }
}
