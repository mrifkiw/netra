import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_empty_state.dart';
import 'package:netra/src/console/netra_icon_seat.dart';
import 'package:netra/src/console/netra_panes.dart';
import 'package:netra/src/console/netra_section.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/ui/netra_bar.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/console/ui/netra_list_group.dart';
import 'package:netra/src/console/ui/netra_shimmer.dart';
import 'package:netra/src/extensions/object_extensions.dart';
import 'package:netra/src/models/netra_inspector.dart';
import 'package:netra/src/netra.dart';

/// The names of the values the app registered. A value is read only when it is
/// chosen.
class NetraLiveValuesScreen extends StatefulWidget {
  const NetraLiveValuesScreen(this.instance, {Key? key}) : super(key: key);

  final Netra instance;

  @override
  State<NetraLiveValuesScreen> createState() => _NetraLiveValuesScreenState();
}

class _NetraLiveValuesScreenState extends State<NetraLiveValuesScreen> {
  /// The value in the details pane.
  final _chosen = ValueNotifier<NetraInspector?>(null);

  @override
  void dispose() {
    _chosen.dispose();
    super.dispose();
  }

  void _open(BuildContext context, NetraInspector inspector) {
    if (NetraPanes.areTwo(context)) {
      _chosen.value = inspector;
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/netra_live_value'),
        builder: (_) =>
            NetraLiveValueScreen(inspector, instance: widget.instance),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final instance = widget.instance;
    final inspectors = instance.inspectors;
    return NetraShell(
      instance: instance,
      builder: (context) => Scaffold(
        appBar: NetraBar(title: Text(instance.strings.liveValues)),
        body: NetraPanes(
          list: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16) +
                EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            children: [
              ValueListenableBuilder(
                valueListenable: _chosen,
                builder: (context, chosen, _) => NetraListGroup(
                  children: [
                    for (final inspector in inspectors)
                      _row(
                        context,
                        inspector,
                        isChosen: identical(chosen, inspector),
                      ),
                  ],
                ),
              ),
            ],
          ),
          details: ValueListenableBuilder(
            valueListenable: _chosen,
            builder: (_, inspector, __) => NetraFade(
              trigger: inspector,
              child: inspector == null
                  ? NetraEmptyState(title: instance.strings.noValueChosen)
                  : NetraLiveValueScreen(
                      inspector,
                      key: ObjectKey(inspector),
                      instance: instance,
                      isPane: true,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    NetraInspector inspector, {
    required bool isChosen,
  }) {
    final colors = Theme.of(context).colorScheme;
    final areTwo = NetraPanes.areTwo(context);
    return ListTile(
      leading: const NetraIconSeat(NetraIcon.live),
      title: Text(inspector.name),
      trailing: areTwo ? null : const Icon(NetraIcons.next),
      selected: areTwo && isChosen,
      selectedColor: colors.onSecondaryContainer,
      selectedTileColor: colors.secondaryContainer,
      onTap: () => _open(context, inspector),
    );
  }
}

/// Reads one value and shows it, with its secrets hidden.
class NetraLiveValueScreen extends StatefulWidget {
  const NetraLiveValueScreen(
    this.inspector, {
    Key? key,
    required this.instance,
    this.isPane = false,
  }) : super(key: key);

  final NetraInspector inspector;
  final Netra instance;

  /// Whether it stands beside the names instead of being a page.
  final bool isPane;

  @override
  State<NetraLiveValueScreen> createState() => _NetraLiveValueScreenState();
}

class _NetraLiveValueScreenState extends State<NetraLiveValueScreen> {
  /// Null until the first read is done.
  NetraSection? _section;
  late DateTime _readAt;
  bool _showsText = false;

  /// Counts reads, so a slow one cannot replace a newer one.
  int _reads = 0;
  bool _isReading = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final read = ++_reads;
    setState(() => _isReading = true);
    final section = await _load();
    if (!mounted || read != _reads) return;
    setState(() {
      _isReading = false;
      _section = section;
      _readAt = DateTime.now();
    });
  }

  Future<NetraSection> _load() async {
    final instance = widget.instance;
    final strings = instance.strings;
    try {
      final value = instance.redactor.value(
        await widget.inspector.read(),
        key: widget.inspector.name,
        maxLength: instance.maxContentLength,
      );
      return NetraSection(
        strings.value,
        value == '' ? null : value.prettyJson,
        value: value,
        isCode: true,
      );
    } catch (error) {
      var text = '${error.runtimeType}';
      try {
        text =
            instance.redactor.limitedText('$error', instance.maxContentLength);
      } catch (_) {}
      return NetraSection(strings.error, text, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final instance = widget.instance;
    final strings = instance.strings;
    final section = _section;

    return NetraDetailsFrame(
      instance: instance,
      isPane: widget.isPane,
      title: NetraSeatTitle(NetraIcon.live, widget.inspector.name),
      actions: (_) => [
        IconButton(
          tooltip: strings.refresh,
          onPressed: _read,
          icon: NetraRounds.turn(
            count: _reads,
            isBusy: _isReading,
            child: const Icon(NetraIcons.refresh),
          ),
        ),
      ],
      body: (context) => section == null
          ? const NetraShimmer()
          : SafeArea(
              top: false,
              bottom: false,
              child: SelectionArea(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Text(
                          strings.readAt(_readAt.asTime),
                          style:
                              Theme.of(context).textTheme.bodyMedium!.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontFeatures: netraTabular,
                                  ),
                        ),
                      ),
                    ),
                    ...section.slivers(
                      context,
                      instance,
                      showsText: _showsText,
                      onSwitch: () => setState(() => _showsText = !_showsText),
                    ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 32 + MediaQuery.paddingOf(context).bottom,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
