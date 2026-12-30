import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_empty_state.dart';
import 'package:netra/src/console/netra_entry_details_screen.dart';
import 'package:netra/src/console/netra_entry_tile.dart';
import 'package:netra/src/console/netra_environments_screen.dart';
import 'package:netra/src/console/netra_export.dart';
import 'package:netra/src/console/netra_gradients.dart';
import 'package:netra/src/console/netra_icon_seat.dart';
import 'package:netra/src/console/netra_live_values_screen.dart';
import 'package:netra/src/console/netra_motion.dart';
import 'package:netra/src/console/netra_panes.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/netra_strings.dart';
import 'package:netra/src/console/ui/netra_bar.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_tab.dart';
import 'package:netra/src/models/netra_tool.dart';
import 'package:netra/src/netra.dart';
import 'package:netra/src/store/netra_logs.dart';

/// The console: every entry in one list, newest first, with the tabs,
/// search and tools at the bottom, near the thumb.
class NetraDashboardScreen extends StatefulWidget {
  final Netra instance;

  const NetraDashboardScreen(
    this.instance, {
    Key? key,
  }) : super(key: key);

  @override
  State<NetraDashboardScreen> createState() => _NetraDashboardScreenState();
}

class _NetraDashboardScreenState extends State<NetraDashboardScreen> {
  final _search = TextEditingController();
  late final _tab = ValueNotifier(widget.instance.tabs.first);

  /// The entry in the details pane.
  final _chosen = ValueNotifier<NetraEntry?>(null);

  @override
  void initState() {
    super.initState();
    widget.instance.button.setConsoleOpen(true);
  }

  @override
  void dispose() {
    _search.dispose();
    _tab.dispose();
    _chosen.dispose();
    widget.instance.button.setConsoleOpen(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final instance = widget.instance;
    final strings = instance.strings;
    // Outside the console's theme.
    final appContext = context;

    return NetraShell(
      instance: instance,
      builder: (context) => Scaffold(
        appBar: NetraBar(
          title: Text(strings.title),
          gradient: NetraGradient.samudra,
          actions: [
            if (instance.onExport != null)
              IconButton(
                tooltip: strings.export,
                onPressed: () => _export(context, instance.onExport!),
                icon: const Icon(NetraIcons.export),
              ),
            NetraMenuButton(
              tooltip: strings.more,
              items: () => _menu(context),
            ),
          ],
        ),
        body: ValueListenableBuilder<NetraTab>(
          valueListenable: _tab,
          builder: (_, tab, __) => NetraPanes(
            // An app's own content has no details to stand beside it.
            showsDetails: tab.builder == null,
            list: LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  Expanded(
                    child: _TabView(
                      tab: _tab,
                      entries: _EntryList(
                        instance: instance,
                        search: _search,
                        tab: _tab,
                        chosen: _chosen,
                        onOpen: _open,
                      ),
                      content: (tab) => _content(context, appContext, tab),
                    ),
                  ),
                  _Controls(
                    instance: instance,
                    search: _search,
                    tab: _tab,
                    // Beside a keyboard in landscape there is only room to type.
                    showsTabs: constraints.maxHeight > 240,
                  ),
                ],
              ),
            ),
            details: ValueListenableBuilder(
              valueListenable: _chosen,
              builder: (_, entry, __) => NetraFade(
                trigger: entry,
                child: entry == null
                    ? NetraEmptyState(title: strings.noEntryChosen)
                    : NetraEntryDetailsScreen(
                        entry,
                        key: ObjectKey(entry),
                        instance: instance,
                        isPane: true,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(
          BuildContext context, BuildContext appContext, NetraTab tab) =>
      MediaQuery.removePadding(
        context: context,
        // The controls are below it.
        removeBottom: true,
        // Otherwise the lists of all tabs would share one controller.
        child: PrimaryScrollController.none(
          child: NetraShell.appContent(
            appContext,
            widget.instance,
            Builder(builder: tab.builder!),
          ),
        ),
      );

  /// Rows are kept, so this looks at the layout only when one is tapped.
  void _open(BuildContext context, NetraEntry entry) {
    if (NetraPanes.areTwo(context)) {
      _chosen.value = entry;
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            NetraEntryDetailsScreen(entry, instance: widget.instance),
        settings: const RouteSettings(name: '/netra_entry_details'),
      ),
    );
  }

  List<NetraMenuItem> _menu(BuildContext context) {
    final instance = widget.instance;
    final strings = instance.strings;
    final button = instance.button;
    return [
      if (instance.onExport == null)
        NetraMenuItem(
          NetraIcons.copy,
          strings.copyAll,
          () => _export(context, (text) => netraCopy(context, instance, text)),
        ),
      if (instance.floatingButton)
        button.isVisible.value
            ? NetraMenuItem(
                NetraIcons.hide,
                strings.hideButton,
                () => button.isHidden.value = true,
              )
            : NetraMenuItem(
                NetraIcons.show,
                strings.showButton,
                () => button.reveal(context),
              ),
      if (instance.hasPassword)
        NetraMenuItem(NetraIcons.lock, strings.lock, () {
          instance.lock();
          Navigator.of(context).pop();
        }),
      NetraMenuItem(
        NetraIcons.delete,
        strings.clear,
        () => _clear(context),
      ),
    ];
  }

  void _export(BuildContext context, void Function(String) send) {
    final logs = widget.instance.logs;
    if (logs.length == 0) {
      netraMessage(context, widget.instance.strings.emptyTitle);
    } else {
      send(netraExport(logs));
    }
  }

  void _clear(BuildContext context) {
    _chosen.value = null;
    final instance = widget.instance;
    final removed = instance.logs.value;
    if (removed.isEmpty) return;
    instance.clear();
    netraMessage(
      context,
      instance.strings.cleared,
      action: SnackBarAction(
        label: instance.strings.undo,
        onPressed: () => instance.logs.restore(removed),
      ),
    );
  }
}

/// How the console shows a tab.
extension on NetraTab {
  /// Null for a tab with content of its own.
  bool Function(NetraEntry)? get matcher {
    final kind = this.kind;
    return switch (kind) {
      null => where,
      NetraTabKind.all => (_) => true,
      NetraTabKind.problems => (entry) => entry.isProblem,
      _ => (entry) => entry.type == kind.type,
    };
  }

  /// Null for [NetraTab.all], where a number says little.
  int? count(NetraLogs logs) {
    final kind = this.kind;
    return switch (kind) {
      null => where == null ? badge?.value : logs.value.where(where!).length,
      NetraTabKind.all => null,
      NetraTabKind.problems => logs.problems,
      _ => logs.count(kind.type!),
    };
  }

  String labelOf(NetraStrings strings) => switch (kind) {
        null => label!,
        NetraTabKind.all => strings.all,
        NetraTabKind.problems => strings.problems,
        NetraTabKind.network => strings.network,
        NetraTabKind.logs => strings.logs,
        NetraTabKind.storage => strings.storage,
        NetraTabKind.navigation => strings.navigation,
      };

  /// With [onChip], the colour of the text on a chosen chip.
  Widget iconOf(BuildContext context, {Color? onChip}) {
    const size = 20.0;
    final kind = this.kind;
    if (kind == null) {
      return Icon(
        icon,
        size: size,
        color: onChip ?? color ?? NetraIcon.logs.toneOf(context).icon,
      );
    }
    if (kind == NetraTabKind.all) {
      // It has no colour of its own.
      return Icon(
        NetraIcons.list,
        size: size,
        color: onChip ?? DefaultTextStyle.of(context).style.color,
      );
    }
    final own = kind == NetraTabKind.problems
        ? NetraIcon.error
        : NetraIcon.ofType(kind.type!);
    return own.widget(size: size, color: onChip ?? own.toneOf(context).icon);
  }

  (String, String?) empty(NetraStrings strings) => switch (kind) {
        null when emptyTitle != null => (emptyTitle!, emptyBody),
        null => (strings.emptyTitle, emptyBody ?? strings.emptyBody),
        NetraTabKind.all => (strings.emptyTitle, strings.emptyBody),
        NetraTabKind.problems => (
            strings.noProblemsTitle,
            strings.noProblemsBody
          ),
        NetraTabKind.network => (strings.noNetworkTitle, strings.noNetworkBody),
        NetraTabKind.logs => (strings.noLogsTitle, strings.noLogsBody),
        NetraTabKind.storage => (strings.noStorageTitle, strings.noStorageBody),
        NetraTabKind.navigation => (
            strings.noNavigationTitle,
            strings.noNavigationBody
          ),
      };
}

/// The chosen tab. Those chosen before stay behind it, so they keep their
/// state.
class _TabView extends StatefulWidget {
  const _TabView({
    Key? key,
    required this.tab,
    required this.entries,
    required this.content,
  }) : super(key: key);

  final ValueNotifier<NetraTab> tab;

  /// The list that all tabs with entries share.
  final Widget entries;

  /// Builds a tab with content of its own.
  final Widget Function(NetraTab tab) content;

  @override
  State<_TabView> createState() => _TabViewState();
}

class _TabViewState extends State<_TabView> {
  /// Null stands for the list of entries.
  final _visited = <NetraTab?>{};

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<NetraTab>(
        valueListenable: widget.tab,
        builder: (context, tab, _) {
          final current = tab.builder == null ? null : tab;
          _visited.add(current);
          return Stack(
            fit: StackFit.expand,
            children: [
              for (final visited in _visited)
                Offstage(
                  key: ObjectKey(visited),
                  offstage: visited != current,
                  child: TickerMode(
                    enabled: visited == current,
                    child: ExcludeFocus(
                      excluding: visited != current,
                      child: visited == null
                          ? widget.entries
                          : widget.content(visited),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

class _EntryList extends StatefulWidget {
  const _EntryList({
    Key? key,
    required this.instance,
    required this.search,
    required this.tab,
    required this.chosen,
    required this.onOpen,
  }) : super(key: key);

  final Netra instance;
  final TextEditingController search;
  final ValueNotifier<NetraTab> tab;
  final ValueNotifier<NetraEntry?> chosen;
  final void Function(BuildContext context, NetraEntry entry) onOpen;

  @override
  State<_EntryList> createState() => _EntryListState();
}

class _EntryListState extends State<_EntryList> {
  final _scroll = ScrollController();

  /// Built rows, forgotten together with their entries.
  final _rows = Expando<Widget>();
  final _arrivals = NetraArrivals();

  /// The last chosen tab with entries.
  late NetraTab _tab = widget.tab.value;
  late var _isInTab = _tab.matcher!;

  List<NetraEntry> _shown = const [];

  /// The newest entry of all when [_shown] was made.
  NetraEntry? _newest;

  /// How many matching entries came after that. They wait while someone reads
  /// further down, so the list does not move under their finger.
  int _waiting = 0;

  String _text = '';

  NetraLogs get _logs => widget.instance.logs;
  bool get _isAtTop => !_scroll.hasClients || _scroll.offset < 8;

  @override
  void initState() {
    super.initState();
    _logs.addListener(_onLogs);
    widget.search.addListener(_onSearch);
    widget.tab.addListener(_onTab);
    _scroll.addListener(_onScroll);
    _update();
  }

  @override
  void dispose() {
    _logs.removeListener(_onLogs);
    widget.search.removeListener(_onSearch);
    widget.tab.removeListener(_onTab);
    _scroll.dispose();
    super.dispose();
  }

  bool _matches(NetraEntry entry) =>
      _isInTab(entry) &&
      // Preparing search text is costly, so only do it for an actual search.
      (_text.isEmpty || entry.searchText.contains(_text));

  void _update() {
    final all = _logs.value;
    _newest = all.isEmpty ? null : all.first;
    _waiting = 0;
    _shown = _text.isEmpty && _tab.kind == NetraTabKind.all
        ? all
        : all.where(_matches).toList();
  }

  void _onLogs() {
    final waiting = _isAtTop ? null : _countWaiting();
    if (waiting == null) {
      // Counted before the update forgets what was newest.
      final arrived = _countWaiting() ?? 0;
      setState(_update);
      _arrivals.add(_shown.take(arrived));
    } else if (waiting != _waiting) {
      setState(() => _waiting = waiting);
    }
  }

  /// Null when what is shown is gone, such as after clearing.
  int? _countWaiting() {
    var count = 0;
    for (final entry in _logs.value) {
      if (identical(entry, _newest)) return count;
      if (_matches(entry)) count++;
    }
    return null;
  }

  void _onScroll() {
    if (_waiting > 0 && _isAtTop) setState(_update);
  }

  void _onSearch() {
    final text = widget.search.text.trim().toLowerCase();
    // Moving the cursor also ends up here.
    if (text == _text) return;
    _text = text;
    _startOver();
  }

  void _onTab() {
    final tab = widget.tab.value;
    // Behind a tab without entries it stays as it was.
    if (tab.builder != null || identical(tab, _tab)) return;
    _tab = tab;
    _isInTab = tab.matcher!;
    _startOver();
  }

  void _startOver() {
    setState(_update);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    if (_shown.isEmpty) return _empty(context);

    return Stack(
      children: [
        Scrollbar(
          controller: _scroll,
          child: ListView.builder(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            itemCount: _shown.length,
            // Keeps a row's state when others arrive above it.
            findChildIndexCallback: (key) {
              final index =
                  _shown.indexOf((key as ObjectKey).value! as NetraEntry);
              return index < 0 ? null : index;
            },
            itemBuilder: (_, index) {
              final entry = _shown[index];
              // The same widget again lets Flutter skip a row that has not
              // changed.
              return _rows[entry] ??= NetraArrival(
                key: ObjectKey(entry),
                entry: entry,
                arrivals: _arrivals,
                child: _EntryRow(
                  entry,
                  instance: widget.instance,
                  chosen: widget.chosen,
                  onOpen: widget.onOpen,
                ),
              );
            },
          ),
        ),
        if (_waiting > 0)
          Positioned(
            top: 8,
            left: 16,
            right: 16,
            child: NetraAppear(
              child: Center(
                child: NetraPress(
                  child: FilledButton.icon(
                    onPressed: _startOver,
                    style: FilledButton.styleFrom(
                      minimumSize: netraButtonSize,
                      elevation: 3,
                    ),
                    icon: const Icon(NetraIcons.arrowUp, size: 18),
                    label: Text(widget.instance.strings.newEntries(_waiting)),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _empty(BuildContext context) {
    final strings = widget.instance.strings;
    final isSearch = _text.isNotEmpty;
    final (title, body) = isSearch
        ? (strings.noMatchTitle, strings.noMatchBody(widget.search.text.trim()))
        : _tab.empty(strings);

    return NetraEmptyState(
      title: title,
      body: body,
      seat: !isSearch && _tab.kind == NetraTabKind.problems
          ? const NetraIconSeat(
              NetraIcon.success,
              size: 56,
              gradient: NetraGradient.sawah,
            )
          : null,
      action: isSearch
          ? TextButton(
              onPressed: widget.search.clear,
              style: TextButton.styleFrom(minimumSize: netraButtonSize),
              child: Text(strings.clearSearch),
            )
          : null,
    );
  }
}

/// Follows the choice itself, so choosing redraws only the rows it changes.
class _EntryRow extends StatefulWidget {
  const _EntryRow(
    this.entry, {
    Key? key,
    required this.instance,
    required this.chosen,
    required this.onOpen,
  }) : super(key: key);

  final NetraEntry entry;
  final Netra instance;
  final ValueNotifier<NetraEntry?> chosen;
  final void Function(BuildContext context, NetraEntry entry) onOpen;

  @override
  State<_EntryRow> createState() => _EntryRowState();
}

class _EntryRowState extends State<_EntryRow> {
  late bool _isChosen = identical(widget.chosen.value, widget.entry);

  @override
  void initState() {
    super.initState();
    widget.chosen.addListener(_update);
  }

  @override
  void dispose() {
    widget.chosen.removeListener(_update);
    super.dispose();
  }

  void _update() {
    final isChosen = identical(widget.chosen.value, widget.entry);
    if (isChosen != _isChosen) setState(() => _isChosen = isChosen);
  }

  @override
  Widget build(BuildContext context) {
    final tile = NetraEntryTile(
      widget.entry,
      instance: widget.instance,
      onTap: () => widget.onOpen(context, widget.entry),
    );
    if (!NetraPanes.areTwo(context)) return tile;
    return MergeSemantics(
      child: Semantics(
        selected: _isChosen,
        child: AnimatedContainer(
          duration: NetraMotion.of(context, NetraMotion.select),
          curve: NetraMotion.curve,
          color: Theme.of(context)
              .colorScheme
              .secondaryContainer
              .withAlpha(_isChosen ? 255 : 0),
          // Keeps the touch and focus colours above the background.
          child: Material(type: MaterialType.transparency, child: tile),
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    Key? key,
    required this.instance,
    required this.search,
    required this.tab,
    required this.showsTabs,
  }) : super(key: key);

  final Netra instance;
  final TextEditingController search;
  final ValueNotifier<NetraTab> tab;
  final bool showsTabs;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final strings = instance.strings;
    final hasTabs = showsTabs && instance.tabs.length > 1;

    return Material(
      color: colors.surface,
      shape: Border(top: BorderSide(color: colors.outlineVariant)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasTabs)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final (index, value) in instance.tabs.indexed)
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: index == 0 ? 0 : 8,
                          ),
                          child: _TabChip(
                            value: value,
                            instance: instance,
                            tab: tab,
                          ),
                        ),
                    ],
                  ),
                ),
              if (hasTabs) const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: ValueListenableBuilder<NetraTab>(
                        valueListenable: tab,
                        // It searches entries only.
                        builder: (_, tab, __) => tab.builder == null
                            ? _searchField(strings)
                            : const SizedBox.shrink(),
                      ),
                    ),
                    if (instance.tools.isNotEmpty ||
                        instance.inspectors.isNotEmpty ||
                        instance.environments != null) ...[
                      const SizedBox(width: 8),
                      NetraMenuButton(
                        icon: NetraIcons.tools,
                        tooltip: strings.tools,
                        // Large text needs the room for the search field.
                        label: netraIsLargeText(context) ? null : strings.tools,
                        items: () => [
                          if (instance.environments != null)
                            NetraMenuItem(
                              NetraIcons.servers,
                              '${strings.environment}: '
                              '${instance.environments!.current()}',
                              () => Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  settings: const RouteSettings(
                                    name: '/netra_environments',
                                  ),
                                  builder: (_) => NetraEnvironmentsScreen(
                                    instance.environments!,
                                    instance: instance,
                                  ),
                                ),
                              ),
                            ),
                          if (instance.inspectors.isNotEmpty)
                            NetraMenuItem(
                              NetraIcons.braces,
                              strings.liveValues,
                              () => Navigator.of(context).push<void>(
                                MaterialPageRoute(
                                  settings: const RouteSettings(
                                    name: '/netra_live_values',
                                  ),
                                  builder: (_) =>
                                      NetraLiveValuesScreen(instance),
                                ),
                              ),
                            ),
                          for (final tool in instance.tools)
                            NetraMenuItem(
                              tool.icon,
                              tool.label,
                              () => _openTool(context, tool),
                              toneOf: NetraIcon.logs.toneOf,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchField(NetraStrings strings) => ValueListenableBuilder(
        valueListenable: search,
        builder: (_, value, __) => TextField(
          controller: search,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: strings.search,
            prefixIcon: const Icon(NetraIcons.search),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: strings.clearSearch,
                    onPressed: search.clear,
                    icon: const Icon(NetraIcons.close),
                  ),
          ),
        ),
      );

  void _openTool(BuildContext context, NetraTool tool) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: '/netra_tool'),
        builder: (appContext) => NetraShell(
          instance: instance,
          builder: (context) => Scaffold(
            appBar: NetraBar(title: Text(tool.label)),
            body: NetraShell.appContent(
              appContext,
              instance,
              Builder(builder: tool.builder),
            ),
          ),
        ),
      ),
    );
  }
}

/// Follows its own number, so a new entry redraws only the chips it changes.
class _TabChip extends StatefulWidget {
  const _TabChip({
    Key? key,
    required this.value,
    required this.instance,
    required this.tab,
  }) : super(key: key);

  final NetraTab value;
  final Netra instance;
  final ValueNotifier<NetraTab> tab;

  @override
  State<_TabChip> createState() => _TabChipState();
}

class _TabChipState extends State<_TabChip> {
  late int? _count = widget.value.count(widget.instance.logs);
  late bool _isSelected = identical(widget.tab.value, widget.value);

  @override
  void initState() {
    super.initState();
    widget.instance.logs.addListener(_update);
    widget.tab.addListener(_update);
    widget.value.badge?.addListener(_update);
  }

  @override
  void dispose() {
    widget.instance.logs.removeListener(_update);
    widget.tab.removeListener(_update);
    widget.value.badge?.removeListener(_update);
    super.dispose();
  }

  void _update() {
    final count = widget.value.count(widget.instance.logs);
    final isSelected = identical(widget.tab.value, widget.value);
    if (count == _count && isSelected == _isSelected) return;
    setState(() {
      _count = count;
      _isSelected = isSelected;
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.value.labelOf(widget.instance.strings);
    final count = _count ?? 0;
    return ChoiceChip(
      showCheckmark: false,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Builder(
            builder: (context) => widget.value.iconOf(
              context,
              // The text's colour, which every theme keeps readable on the
              // chip.
              onChip:
                  _isSelected ? DefaultTextStyle.of(context).style.color : null,
            ),
          ),
          const SizedBox(width: 6),
          NetraFade(
            trigger: count,
            duration: NetraMotion.select,
            pause: const Duration(seconds: 1),
            child: Text(count == 0 ? label : '$label $count'),
          ),
        ],
      ),
      selected: _isSelected,
      onSelected: (_) => widget.tab.value = widget.value,
    );
  }
}
