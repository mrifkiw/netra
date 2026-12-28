import 'package:flutter/material.dart';
import 'package:netra/netra.dart';
import 'package:netra/src/console/netra_theme_wrapper.dart';
import 'package:netra/src/extensions/entry_extensions.dart';
import 'package:netra/src/extensions/object_extensions.dart';
import 'package:netra/src/extensions/string_extensions.dart';

enum MenuItem { copy, copyCurl, share }

class NetworkLogEntryDetailsScreen extends StatefulWidget {
  final NetworkNetraEntry entry;
  final Netra instance;

  const NetworkLogEntryDetailsScreen(
    this.entry, {
    Key? key,
    required this.instance,
  }) : super(key: key);

  @override
  State<NetworkLogEntryDetailsScreen> createState() =>
      _NetworkLogEntryDetailsScreenState();
}

class _NetworkLogEntryDetailsScreenState
    extends State<NetworkLogEntryDetailsScreen> {
  final ScrollController _scrollController1 = ScrollController();
  final ScrollController _scrollController2 = ScrollController();

  bool get _isFull => widget.entry.capture == NetraNetworkCapture.full;

  // Formatted once, and only for the request that is opened.
  late final _requestHeaders = widget.entry.request.headers.prettyJson;
  late final _requestBody = widget.entry.request.body.prettyJson;
  late final _responseHeaders = widget.entry.response.headers.prettyJson;
  late final _responseBody = widget.entry.response.body.prettyJson;

  @override
  void dispose() {
    _scrollController1.dispose();
    _scrollController2.dispose();
    super.dispose();
  }

  void handleClick(BuildContext context, MenuItem item) {
    switch (item) {
      case MenuItem.copy:
        final String text = widget.entry.toString();

        text.copyToClipboard(context);
        break;
      case MenuItem.copyCurl:
        final String cmd = widget.entry.toCurlCommand();

        cmd.copyToClipboard(context);
        break;
      case MenuItem.share:
        final String text = widget.entry.toString();

        widget.instance.onShare?.call(text);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return NetraThemeWrapper(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: Navigator.of(context).pop,
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(
            [
              widget.entry.asReadableDuration,
              if (widget.entry.asReadableSize != null)
                widget.entry.asReadableSize,
            ].join(', '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            PopupMenuButton<MenuItem>(
              tooltip: 'More',
              icon: const Icon(Icons.more_vert),
              onSelected: (item) {
                handleClick(context, item);
              },
              itemBuilder: (_) {
                return <PopupMenuEntry<MenuItem>>[
                  const PopupMenuItem<MenuItem>(
                    value: MenuItem.copy,
                    child: Text('Copy'),
                  ),
                  if (_isFull)
                    const PopupMenuItem<MenuItem>(
                      value: MenuItem.copyCurl,
                      child: Text('Copy cURL'),
                    ),
                  if (widget.instance.onShare != null)
                    const PopupMenuItem<MenuItem>(
                      value: MenuItem.share,
                      child: Text('Share'),
                    ),
                ];
              },
            ),
            const SizedBox(width: 12.0),
          ],
        ),
        body: DefaultTabController(
          length: 2,
          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'Request'),
                  Tab(text: 'Response'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    Scrollbar(
                      controller: _scrollController1,
                      child: ListView(
                        controller: _scrollController1,
                        children: [
                          SelectableCopiableTile(
                            title: 'METHOD',
                            subtitle: widget.entry.request.method,
                          ),
                          const Divider(height: 0.0),
                          SelectableCopiableTile(
                            title: 'URL',
                            subtitle: widget.entry.request.url,
                          ),
                          if (_isFull) ...[
                            const Divider(height: 0.0),
                            SelectableCopiableTile(
                              title: 'HEADERS',
                              subtitle: _requestHeaders,
                            ),
                          ],
                          if (_isFull &&
                              widget.entry.request.method != 'GET') ...[
                            const Divider(height: 0.0),
                            SelectableCopiableTile(
                              title: 'BODY',
                              subtitle: _requestBody,
                            ),
                          ],
                        ],
                      ),
                    ),
                    Scrollbar(
                      controller: _scrollController2,
                      child: ListView(
                        controller: _scrollController2,
                        children: [
                          SelectableCopiableTile(
                            title: 'STATUS',
                            subtitle: widget.entry.statusLabel,
                          ),
                          if (_isFull) ...[
                            const Divider(height: 0.0),
                            SelectableCopiableTile(
                              title: 'HEADERS',
                              subtitle: _responseHeaders,
                            ),
                            const Divider(height: 0.0),
                            SelectableCopiableTile(
                              title: 'BODY',
                              subtitle: _responseBody,
                            ),
                          ] else
                            const ListTile(
                              subtitle: Text(
                                'Headers and bodies are not kept. Set networkCapture to full to see them.',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SelectableCopiableTile extends StatelessWidget {
  final String title;
  final String subtitle;

  const SelectableCopiableTile({
    required this.title,
    required this.subtitle,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => _copyToClipboard(context),
      title: SelectableText(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
        ),
        onTap: () => _copyToClipboard(context),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4.0),
        child: SelectableText(
          subtitle,
          onTap: () => _copyToClipboard(context),
        ),
      ),
      // trailing: const Icon(Icons.copy),
    );
  }

  Future<void> _copyToClipboard(BuildContext context) {
    return subtitle.copyToClipboard(context);
  }
}
