import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_icon_seat.dart';
import 'package:netra/src/console/netra_section.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/extensions/object_extensions.dart';
import 'package:netra/src/models/netra_inspector.dart';
import 'package:netra/src/netra.dart';

/// The names of the values the app registered. Nothing is read here.
class NetraLiveValuesScreen extends StatelessWidget {
  const NetraLiveValuesScreen(this.instance, {Key? key}) : super(key: key);

  final Netra instance;

  @override
  Widget build(BuildContext context) {
    final inspectors = instance.inspectors;
    return NetraShell(
      instance: instance,
      builder: (context) => Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(instance.strings.liveValues),
        ),
        body: ListView.builder(
          itemCount: inspectors.length,
          itemBuilder: (context, index) => ListTile(
            leading: const NetraIconSeat(NetraIcon.live),
            title: Text(inspectors[index].name),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                settings: const RouteSettings(name: '/netra_live_value'),
                builder: (_) => NetraLiveValueScreen(
                  inspectors[index],
                  instance: instance,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reads one value and shows it, with its secrets hidden.
class NetraLiveValueScreen extends StatefulWidget {
  const NetraLiveValueScreen(
    this.inspector, {
    Key? key,
    required this.instance,
  }) : super(key: key);

  final NetraInspector inspector;
  final Netra instance;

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

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final read = ++_reads;
    final section = await _load();
    if (!mounted || read != _reads) return;
    setState(() {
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

    return NetraShell(
      instance: instance,
      builder: (context) => Scaffold(
        appBar: AppBar(
          leading: const BackButton(),
          title: Text(widget.inspector.name),
          actions: [
            IconButton(
              tooltip: strings.refresh,
              onPressed: _read,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: section == null
            ? const Center(child: CircularProgressIndicator())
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
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium!
                                .copyWith(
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
                        onSwitch: () =>
                            setState(() => _showsText = !_showsText),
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
}
