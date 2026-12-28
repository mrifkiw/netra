import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:netra/src/console/netra_theme.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_tool.dart';
import 'package:netra/src/models/netra_type.dart';
import 'package:netra/src/netra.dart';
import 'package:netra/src/store/netra_logs.dart';

/// The console: every entry in one list, newest first, with the filters,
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
  final _filter = ValueNotifier(_Filter.all);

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
    _filter.dispose();
    _chosen.dispose();
    widget.instance.button.setConsoleOpen(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final instance = widget.instance;
    final strings = instance.strings;

    return NetraShell(
      instance: instance,
      builder: (context) => Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(strings.title),
          // The buttons lie on the highlight, so it is weak here.
          flexibleSpace: const NetraGradientBox(
            NetraGradient.samudra,
            highlightAlpha: 63,
            highlightRadius: 2,
          ),
          foregroundColor: _onBar(context),
          titleTextStyle: Theme.of(context)
              .appBarTheme
              .titleTextStyle
              ?.copyWith(color: _onBar(context)),
          systemOverlayStyle: _onBar(context) == null
              ? null
              : const SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: Brightness.light,
                  statusBarBrightness: Brightness.dark,
                ),
          actions: [
            if (instance.onExport != null)
              IconButton(
                tooltip: strings.export,
                onPressed: () => _export(context, instance.onExport!),
                icon: const Icon(Icons.ios_share_rounded),
              ),
            NetraMenuButton(
              tooltip: strings.more,
              items: () => _menu(context),
            ),
          ],
        ),
        body: NetraPanes(
          list: LayoutBuilder(
            builder: (context, constraints) => Column(
              children: [
                Expanded(
                  child: _EntryList(
                    instance: instance,
                    search: _search,
                    filter: _filter,
                    chosen: _chosen,
                    onOpen: _open,
                  ),
                ),
                _Controls(
                  instance: instance,
                  search: _search,
                  filter: _filter,
                  // Beside a keyboard in landscape there is only room to type.
                  showsFilters: constraints.maxHeight > 240,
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
    );
  }

  /// Null when the theme has no gradients: then the bar keeps its own colours.
  static Color? _onBar(BuildContext context) =>
      NetraGradient.samudra.foregroundOf(context);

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
          Icons.copy_rounded,
          strings.copyAll,
          () => _export(context, (text) => netraCopy(context, instance, text)),
        ),
      if (instance.floatingButton)
        button.isVisible.value
            ? NetraMenuItem(
                Icons.visibility_off_outlined,
                strings.hideButton,
                () => button.isHidden.value = true,
              )
            : NetraMenuItem(
                Icons.visibility_outlined,
                strings.showButton,
                () => button.reveal(context),
              ),
      if (instance.hasPassword)
        NetraMenuItem(Icons.lock_rounded, strings.lock, () {
          instance.lock();
          Navigator.of(context).pop();
        }),
      NetraMenuItem(
        Icons.delete_outline_rounded,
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

enum _Filter {
  all,
  problems,
  network(NetraType.network),
  logs(NetraType.plain),
  storage(NetraType.database),
  navigation(NetraType.navigation);

  const _Filter([this.type]);

  final NetraType? type;

  bool matches(NetraEntry entry) => switch (this) {
        all => true,
        problems => entry.isProblem,
        _ => entry.type == type,
      };

  /// Null for [all], where a number says little.
  int? count(NetraLogs logs) => switch (this) {
        all => null,
        problems => logs.problems,
        _ => logs.count(type!),
      };

  String label(NetraStrings strings) => switch (this) {
        all => strings.all,
        problems => strings.problems,
        network => strings.network,
        logs => strings.logs,
        storage => strings.storage,
        navigation => strings.navigation,
      };

  /// Null for [all], which has no colour of its own.
  NetraIcon? get icon => switch (this) {
        all => null,
        problems => NetraIcon.error,
        _ => NetraIcon.ofType(type!),
      };

  (String, String) empty(NetraStrings strings) => switch (this) {
        all => (strings.emptyTitle, strings.emptyBody),
        problems => (strings.noProblemsTitle, strings.noProblemsBody),
        network => (strings.noNetworkTitle, strings.noNetworkBody),
        logs => (strings.noLogsTitle, strings.noLogsBody),
        storage => (strings.noStorageTitle, strings.noStorageBody),
        navigation => (strings.noNavigationTitle, strings.noNavigationBody),
      };
}

class _EntryList extends StatefulWidget {
  const _EntryList({
    Key? key,
    required this.instance,
    required this.search,
    required this.filter,
    required this.chosen,
    required this.onOpen,
  }) : super(key: key);

  final Netra instance;
  final TextEditingController search;
  final ValueNotifier<_Filter> filter;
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
    widget.filter.addListener(_startOver);
    _scroll.addListener(_onScroll);
    _update();
  }

  @override
  void dispose() {
    _logs.removeListener(_onLogs);
    widget.search.removeListener(_onSearch);
    widget.filter.removeListener(_startOver);
    _scroll.dispose();
    super.dispose();
  }

  bool _matches(NetraEntry entry) =>
      widget.filter.value.matches(entry) &&
      // Preparing search text is costly, so only do it for an actual search.
      (_text.isEmpty || entry.searchText.contains(_text));

  void _update() {
    final all = _logs.value;
    _newest = all.isEmpty ? null : all.first;
    _waiting = 0;
    _shown = _text.isEmpty && widget.filter.value == _Filter.all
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
                    icon: const Icon(Icons.arrow_upward_rounded, size: 18),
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
        : widget.filter.value.empty(strings);

    return NetraEmptyState(
      title: title,
      body: body,
      seat: !isSearch && widget.filter.value == _Filter.problems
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
    required this.filter,
    required this.showsFilters,
  }) : super(key: key);

  final Netra instance;
  final TextEditingController search;
  final ValueNotifier<_Filter> filter;
  final bool showsFilters;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final strings = instance.strings;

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
              if (showsFilters)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final value in _Filter.values)
                        Padding(
                          padding: EdgeInsetsDirectional.only(
                            end: value == _Filter.values.last ? 0 : 8,
                          ),
                          child: _FilterChip(
                            value: value,
                            instance: instance,
                            filter: filter,
                          ),
                        ),
                    ],
                  ),
                ),
              if (showsFilters) const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(child: _searchField(strings)),
                    if (instance.tools.isNotEmpty ||
                        instance.inspectors.isNotEmpty ||
                        instance.environments != null) ...[
                      const SizedBox(width: 8),
                      NetraMenuButton(
                        icon: Icons.handyman_outlined,
                        tooltip: strings.tools,
                        // Large text needs the room for the search field.
                        label: netraIsLargeText(context) ? null : strings.tools,
                        items: () => [
                          if (instance.environments != null)
                            NetraMenuItem(
                              Icons.dns_rounded,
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
                              Icons.data_object_rounded,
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
            isDense: true,
            hintText: strings.search,
            border: const OutlineInputBorder(borderRadius: NetraRadius.control),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: strings.clearSearch,
                    onPressed: search.clear,
                    icon: const Icon(Icons.close_rounded),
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
            appBar: AppBar(
              leading: const BackButton(),
              title: Text(tool.label),
            ),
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
class _FilterChip extends StatefulWidget {
  const _FilterChip({
    Key? key,
    required this.value,
    required this.instance,
    required this.filter,
  }) : super(key: key);

  final _Filter value;
  final Netra instance;
  final ValueNotifier<_Filter> filter;

  @override
  State<_FilterChip> createState() => _FilterChipState();
}

class _FilterChipState extends State<_FilterChip> {
  late int? _count = widget.value.count(widget.instance.logs);
  late bool _isSelected = widget.filter.value == widget.value;

  @override
  void initState() {
    super.initState();
    widget.instance.logs.addListener(_update);
    widget.filter.addListener(_update);
  }

  @override
  void dispose() {
    widget.instance.logs.removeListener(_update);
    widget.filter.removeListener(_update);
    super.dispose();
  }

  void _update() {
    final count = widget.value.count(widget.instance.logs);
    final isSelected = widget.filter.value == widget.value;
    if (count == _count && isSelected == _isSelected) return;
    setState(() {
      _count = count;
      _isSelected = isSelected;
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.value.label(widget.instance.strings);
    final count = _count ?? 0;
    final icon = widget.value.icon;
    return ChoiceChip(
      showCheckmark: false,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Builder(
            builder: (context) => Icon(
              icon?.data ?? Icons.list_rounded,
              size: 18,
              // Selected, it takes the text's colour, which every theme keeps
              // readable on the chip.
              color: _isSelected || icon == null
                  ? DefaultTextStyle.of(context).style.color
                  : icon.toneOf(context).icon,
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
      onSelected: (_) => widget.filter.value = widget.value,
    );
  }
}
