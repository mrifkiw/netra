import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_colors.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/extensions/entry_extensions.dart';
import 'package:netra/src/extensions/object_extensions.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_level.dart';
import 'package:netra/src/models/netra_network_capture.dart';
import 'package:netra/src/netra.dart';

/// Everything that is kept of one entry.
class NetraEntryDetailsScreen extends StatefulWidget {
  const NetraEntryDetailsScreen(
    this.entry, {
    Key? key,
    required this.instance,
  }) : super(key: key);

  final NetraEntry entry;
  final Netra instance;

  @override
  State<NetraEntryDetailsScreen> createState() =>
      _NetraEntryDetailsScreenState();
}

class _NetraEntryDetailsScreenState extends State<NetraEntryDetailsScreen> {
  bool _showsRequest = false;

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

    return NetraShell(
      instance: instance,
      builder: (context) => Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(_title()),
          actions: [
            IconButton(
              tooltip: strings.copyAll,
              onPressed: () => netraCopy(context, instance, '$entry'),
              icon: const Icon(Icons.copy_rounded),
            ),
            if (_isFullRequest || instance.onShare != null)
              NetraMenuButton(
                tooltip: strings.more,
                items: () => [
                  if (_isFullRequest)
                    NetraMenuItem(
                      Icons.terminal_rounded,
                      strings.copyCurl,
                      () => netraCopy(
                        context,
                        instance,
                        (entry as NetworkNetraEntry).toCurlCommand(),
                      ),
                    ),
                  if (instance.onShare != null)
                    NetraMenuItem(
                      Icons.share_rounded,
                      strings.share,
                      () => instance.onShare!('$entry'),
                    ),
                ],
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: SelectionArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: _facts(context)),
                for (final section in _sections) ..._slivers(context, section),
                if (_isFullRequest) ...[
                  SliverToBoxAdapter(child: _sideSwitch()),
                  for (final section in _showsRequest ? _request : _response)
                    ..._slivers(context, section),
                ],
                if (entry is NetworkNetraEntry && !_isFullRequest)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                      child: Text(
                        strings.notCaptured,
                        style: _muted(context),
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
      ),
    );
  }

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
    final colors = Theme.of(context).colorScheme;
    final facts = <(String, String, Color?)>[
      if (entry is NetworkNetraEntry) ...[
        (
          strings.status,
          entry.response.statusCode == null && entry.response.error == null
              ? strings.noResponse
              : entry.statusLabel,
          entry.isProblem
              ? colors.error
              : entry.isSuccess
                  ? NetraColors.of(context).success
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
            NetraLevel.error => colors.error,
            NetraLevel.warning => NetraColors.of(context).warning,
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

    final value = Theme.of(context).textTheme.bodyMedium!.copyWith(
          color: colors.onSurface,
          fontFeatures: netraTabular,
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          for (final (name, text, color) in facts)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(name, style: _muted(context)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 5,
                    child: Text(
                      text,
                      style: color == null
                          ? value
                          : value.copyWith(
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _sideSwitch() {
    final strings = widget.instance.strings;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(value: false, label: Text(strings.response)),
          ButtonSegment(value: true, label: Text(strings.request)),
        ],
        selected: {_showsRequest},
        onSelectionChanged: (value) =>
            setState(() => _showsRequest = value.single),
      ),
    );
  }

  List<_Section> _entrySections() {
    final entry = _entry;
    final strings = widget.instance.strings;
    return [
      if (entry is NetworkNetraEntry) _Section(strings.url, entry.request.url),
      if (entry is PlainNetraEntry) ...[
        _Section(strings.message, entry.message),
        if (entry.stackTrace != null)
          _Section(strings.stackTrace, entry.stackTrace!, isCode: true),
      ],
      if (entry is DatabaseNetraEntry)
        _Section(entry.target, entry.value.prettyJson, isCode: true),
      if (entry is NavigatorNetraEntry) ...[
        _Section(entry.action.name, entry.routeName),
        if (entry.arguments != null)
          _Section(
            strings.arguments,
            entry.arguments.prettyJson,
            isCode: true,
          ),
      ],
    ];
  }

  List<_Section> _sideSections(Map<String, dynamic>? headers, Object? body) {
    final strings = widget.instance.strings;
    final hasBody = body != null && body != '';
    return [
      _Section(strings.body, hasBody ? body.prettyJson : null, isCode: true),
      _Section(
        strings.headers,
        headers == null || headers.isEmpty
            ? null
            : headers.entries.map((e) => '${e.key}: ${e.value}').join('\n'),
        isCode: true,
      ),
    ];
  }

  List<Widget> _slivers(BuildContext context, _Section section) {
    final theme = Theme.of(context);
    final strings = widget.instance.strings;
    final style = theme.textTheme.bodyMedium!.copyWith(
      color: theme.colorScheme.onSurface,
      height: 1.45,
    );

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(section.title, style: theme.textTheme.titleSmall),
                ),
              ),
              if (section.text == null)
                const SizedBox(height: 48)
              else
                IconButton(
                  tooltip: '${strings.copy}: ${section.title}',
                  onPressed: () =>
                      netraCopy(context, widget.instance, section.text!),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: section.text == null
            ? SliverToBoxAdapter(
                child: Text(strings.empty, style: _muted(context)),
              )
            : SliverList.builder(
                itemCount: section.parts.length,
                itemBuilder: (_, index) => Text(
                  section.parts[index],
                  style: section.isCode
                      ? style.copyWith(
                          fontSize: 12.5,
                          fontFamily: 'monospace',
                          fontFamilyFallback: const ['Menlo', 'Courier'],
                        )
                      : style,
                ),
              ),
      ),
    ];
  }
}

class _Section {
  _Section(this.title, this.text, {this.isCode = false});

  final String title;

  /// Null: there is nothing.
  final String? text;
  final bool isCode;

  /// [text] in pieces, so only what is on screen is laid out.
  late final List<String> parts = _split(text!);

  static List<String> _split(String text) {
    const lines = 30;
    const longest = 2000;

    final parts = <String>[];
    final part = <String>[];
    void close() {
      if (part.isNotEmpty) parts.add(part.join('\n'));
      part.clear();
    }

    for (var line in text.split('\n')) {
      if (line.length > longest) {
        close();
        for (; line.length > longest; line = line.substring(longest)) {
          parts.add(line.substring(0, longest));
        }
      }
      part.add(line);
      if (part.length == lines) close();
    }
    close();
    return parts;
  }
}
