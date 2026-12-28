import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_effects.dart';
import 'package:netra/src/console/netra_icon_seat.dart';
import 'package:netra/src/console/netra_panes.dart';
import 'package:netra/src/console/netra_section.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/console/ui/netra_icons.dart';
import 'package:netra/src/console/ui/netra_info_row.dart';
import 'package:netra/src/console/ui/netra_segments.dart';
import 'package:netra/src/extensions/entry_extensions.dart';
import 'package:netra/src/extensions/object_extensions.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_level.dart';
import 'package:netra/src/models/netra_network_capture.dart';
import 'package:netra/src/netra.dart';

/// Everything that is kept of one entry. Give it a key of its entry where the
/// entry can change, as it prepares its sections once.
class NetraEntryDetailsScreen extends StatefulWidget {
  const NetraEntryDetailsScreen(
    this.entry, {
    Key? key,
    required this.instance,
    this.isPane = false,
  }) : super(key: key);

  final NetraEntry entry;
  final Netra instance;

  /// Whether it stands beside the list instead of being a page.
  final bool isPane;

  @override
  State<NetraEntryDetailsScreen> createState() =>
      _NetraEntryDetailsScreenState();
}

class _NetraEntryDetailsScreenState extends State<NetraEntryDetailsScreen> {
  bool _showsRequest = false;
  bool _showsText = false;

  // Prepared once, and only for the side that is opened.
  late final _sections = _entrySections();
  late final _request = _sideSections(
    (widget.entry as NetworkNetraEntry).request.headers,
    (widget.entry as NetworkNetraEntry).request.body,
  );
  late final _response = _sideSections(
    (widget.entry as NetworkNetraEntry).response.headers,
    (widget.entry as NetworkNetraEntry).response.body,
  );

  NetraEntry get _entry => widget.entry;

  bool get _isFullRequest {
    final entry = _entry;
    return entry is NetworkNetraEntry &&
        entry.capture == NetraNetworkCapture.full;
  }

  @override
  Widget build(BuildContext context) {
    final instance = widget.instance;
    final strings = instance.strings;
    final entry = _entry;

    return NetraDetailsFrame(
      instance: instance,
      isPane: widget.isPane,
      title: NetraSeatTitle(NetraIcon.of(entry), _title()),
      actions: (context) => [
        NetraCopyButton(
          instance: instance,
          tooltip: strings.copyAll,
          text: () => '$entry',
        ),
        if (_isFullRequest || instance.onShare != null)
          NetraMenuButton(
            tooltip: strings.more,
            items: () => [
              if (_isFullRequest)
                NetraMenuItem(
                  NetraIcons.terminal,
                  strings.copyCurl,
                  () => netraCopy(
                    context,
                    instance,
                    (entry as NetworkNetraEntry).toCurlCommand(),
                  ),
                ),
              if (instance.onShare != null)
                NetraMenuItem(
                  NetraIcons.share,
                  strings.share,
                  () => instance.onShare!('$entry'),
                ),
            ],
          ),
      ],
      body: (context) => SafeArea(
        top: false,
        bottom: false,
        child: SelectionArea(
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: netraReadable(_facts(context))),
              for (final section in _sections) ..._slivers(context, section),
              if (_isFullRequest) ...[
                SliverToBoxAdapter(child: netraReadable(_sideSwitch())),
                for (final section in _showsRequest ? _request : _response)
                  ..._slivers(context, section),
              ],
              if (entry is NetworkNetraEntry && !_isFullRequest)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                    child: netraReadable(
                      Text(strings.notCaptured, style: _muted(context)),
                    ),
                  ),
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

  List<Widget> _slivers(BuildContext context, NetraSection section) =>
      section.slivers(
        context,
        widget.instance,
        showsText: _showsText,
        onSwitch: () => setState(() => _showsText = !_showsText),
      );

  String _title() {
    final entry = _entry;
    final strings = widget.instance.strings;
    if (entry is NetworkNetraEntry) return entry.request.method.toUpperCase();
    if (entry is DatabaseNetraEntry) return strings.storage;
    if (entry is NavigatorNetraEntry) return strings.navigation;
    return strings.message;
  }

  TextStyle _muted(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodyMedium!
        .copyWith(color: theme.colorScheme.onSurfaceVariant);
  }

  Widget _facts(BuildContext context) {
    final entry = _entry;
    final strings = widget.instance.strings;
    final facts = <(String, String, NetraIcon?)>[
      if (entry is NetworkNetraEntry) ...[
        (
          strings.status,
          entry.response.statusCode == null && entry.response.error == null
              ? strings.noResponse
              : entry.statusLabel,
          entry.isProblem
              ? NetraIcon.error
              : entry.isSuccess
                  ? NetraIcon.success
                  : null,
        ),
        if (entry.response.statusCode != null && entry.response.error != null)
          (strings.error, entry.response.error!, null),
      ],
      if (entry is PlainNetraEntry)
        (
          strings.level,
          entry.level.name,
          switch (entry.level) {
            NetraLevel.error => NetraIcon.error,
            NetraLevel.warning => NetraIcon.warning,
            _ => null,
          },
        ),
      if (entry is NavigatorNetraEntry && entry.previousRouteName != null)
        (strings.from, entry.previousRouteName!, null),
      if (entry is PlainNetraEntry && entry.source != null)
        (strings.source, entry.source!, null),
      if (entry is DatabaseNetraEntry) (strings.source, entry.source, null),
      (strings.time, entry.timeFormatted, null),
      if (entry is NetworkNetraEntry) ...[
        if (entry.hasDuration)
          (strings.duration, entry.asReadableDuration, null),
        if (entry.asReadableSize != null)
          (strings.size, entry.asReadableSize!, null),
      ],
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          for (final (name, text, status) in facts)
            NetraInfoRow(name, text, status: status),
        ],
      ),
    );
  }

  Widget _sideSwitch() {
    final strings = widget.instance.strings;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: NetraSegments<bool>(
        options: [(false, strings.response), (true, strings.request)],
        selected: _showsRequest,
        onSelected: (value) => setState(() => _showsRequest = value),
      ),
    );
  }

  List<NetraSection> _entrySections() {
    final entry = _entry;
    final strings = widget.instance.strings;
    return [
      if (entry is NetworkNetraEntry)
        NetraSection(strings.url, entry.request.url, isCode: true),
      if (entry is PlainNetraEntry) ...[
        NetraSection(strings.message, entry.message),
        if (entry.stackTrace != null)
          NetraSection(strings.stackTrace, entry.stackTrace!, isCode: true),
      ],
      if (entry is DatabaseNetraEntry)
        NetraSection(entry.target, entry.value.prettyJson,
            value: entry.value, isCode: true),
      if (entry is NavigatorNetraEntry) ...[
        NetraSection(entry.action.name, entry.routeName, isCode: true),
        if (entry.arguments != null)
          NetraSection(
            strings.arguments,
            entry.arguments.prettyJson,
            value: entry.arguments,
            isCode: true,
          ),
      ],
    ];
  }

  List<NetraSection> _sideSections(
      Map<String, dynamic>? headers, Object? body) {
    final strings = widget.instance.strings;
    final hasBody = body != null && body != '';
    return [
      NetraSection(strings.body, hasBody ? body.prettyJson : null,
          value: body, isCode: true),
      NetraSection(
        strings.headers,
        headers == null || headers.isEmpty
            ? null
            : headers.entries.map((e) => '${e.key}: ${e.value}').join('\n'),
        isCode: true,
      ),
    ];
  }
}
