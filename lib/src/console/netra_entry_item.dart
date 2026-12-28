import 'package:flutter/material.dart';
import 'package:netra/netra.dart';
import 'package:netra/src/console/expandable_text.dart';
import 'package:netra/src/console/network_log_entry_details_screen.dart';
import 'package:netra/src/extensions/entry_extensions.dart';
import 'package:netra/src/extensions/string_extensions.dart';

class NetraEntryItem extends StatelessWidget {
  final NetraEntry entry;
  final Netra instance;

  const NetraEntryItem(
    this.entry, {
    Key? key,
    required this.instance,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (entry is NetworkNetraEntry) {
      return _NetworkItem(
        entry: entry as NetworkNetraEntry,
        instance: instance,
      );
    } else if (entry is PlainNetraEntry) {
      return _PlainItem(
        entry: entry as PlainNetraEntry,
      );
    } else if (entry is DatabaseNetraEntry) {
      return _DatabaseItem(
        entry: entry as DatabaseNetraEntry,
      );
    } else if (entry is NavigatorNetraEntry) {
      return _NavigationItem(
        entry: entry as NavigatorNetraEntry,
      );
    } else {
      return const FlutterLogo();
    }
  }
}

class _PlainItem extends StatelessWidget {
  final PlainNetraEntry entry;

  const _PlainItem({
    Key? key,
    required this.entry,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      onTap: () {
        entry.message.copyToClipboard(context);
      },
      title: Row(
        children: [
          const Icon(
            Icons.bug_report,
            size: 20.0,
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: ExpandableText(
              text: entry.message,
              style: const TextStyle(
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
      subtitle: Text(
        '${entry.timeFormatted} ${entry.source != null ? '• ${entry.source}' : ''}',
        style: const TextStyle(
          fontSize: 12.0,
          color: Colors.grey,
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  final NavigatorNetraEntry entry;

  const _NavigationItem({
    Key? key,
    required this.entry,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final action = entry.action;

    return ListTile(
      dense: true,
      title: Row(
        children: [
          Icon(
            entry.action == NavigationAction.push
                ? Icons.arrow_forward
                : entry.action == NavigationAction.pop
                    ? Icons.arrow_back
                    : entry.action == NavigationAction.replace
                        ? Icons.swap_horiz
                        : Icons.remove,
            color: entry.action == NavigationAction.push
                ? Colors.green
                : entry.action == NavigationAction.pop
                    ? Colors.red
                    : Colors.grey.shade900,
            size: 20.0,
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$action ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: entry.message.substring('$action '.length)),
                ],
              ),
              style: const TextStyle(fontSize: 14.0, height: 22 / 14),
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4.0),
        child: Text(
          entry.timeFormatted,
          style: const TextStyle(
            fontSize: 12.0,
            color: Colors.grey,
          ),
        ),
      ),
    );
  }
}

class _NetworkItem extends StatelessWidget {
  final NetworkNetraEntry entry;
  final Netra instance;

  bool get _isSuccess {
    final code = entry.response.statusCode;
    return code != null && code >= 200 && code < 300;
  }

  const _NetworkItem({
    Key? key,
    required this.entry,
    required this.instance,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) {
              return NetworkLogEntryDetailsScreen(
                entry,
                instance: instance,
              );
            },
            settings: const RouteSettings(name: '/netra_entry_details'),
          ),
        );
      },
      title: Row(
        children: [
          Icon(
            _isSuccess ? Icons.public_rounded : Icons.public_off_rounded,
            color: _isSuccess
                ? Colors.green
                : entry.response.statusCode == null &&
                        entry.response.error == null
                    ? Colors.grey
                    : Colors.red,
            size: 20.0,
          ),
          const SizedBox(width: 8.0),
          Text(
            entry.request.method,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      subtitle: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            // TODO: can also display the path
            entry.request.url,
            // Uri.parse(entry.request.url).path,
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
            style: const TextStyle(fontSize: 14.0),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2.0),
            child: Text(
              [
                entry.timeFormatted,
                entry.asReadableDuration,
                if (entry.asReadableSize != null) entry.asReadableSize,
                if (entry.response.error != null) entry.response.error,
              ].join(' • '),
              style: const TextStyle(
                fontSize: 12.0,
                color: Colors.grey,
              ),
            ),
          ),
        ],
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: Colors.grey,
      ),
    );
  }
}

class _DatabaseItem extends StatelessWidget {
  final DatabaseNetraEntry entry;

  const _DatabaseItem({
    Key? key,
    required this.entry,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16.0),
      onTap: () {
        entry.value?.toString().copyToClipboard(context);
      },
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Icon(
              Icons.save_as_rounded,
              size: 20.0,
            ),
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: ExpandableText(
              title: '${entry.target}: ',
              text: '${entry.value}',
              style: const TextStyle(
                fontSize: 14.0,
                height: 22 / 14,
              ),
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 2.0),
        child: Text(
          '${entry.timeFormatted} • ${entry.source.toString()}',
          style: const TextStyle(
            fontSize: 12.0,
            color: Colors.grey,
          ),
        ),
      ),
    );
  }
}
