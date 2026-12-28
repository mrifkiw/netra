import 'package:flutter/material.dart';
import 'package:netra/src/console/netra_colors.dart';
import 'package:netra/src/console/netra_entry_details_screen.dart';
import 'package:netra/src/console/netra_icon_seat.dart';
import 'package:netra/src/console/netra_shell.dart';
import 'package:netra/src/extensions/entry_extensions.dart';
import 'package:netra/src/models/navigation_action.dart';
import 'package:netra/src/models/netra_entry.dart';
import 'package:netra/src/models/netra_level.dart';
import 'package:netra/src/netra.dart';

/// One row of the console. Tap opens the entry, a long press copies it.
class NetraEntryTile extends StatelessWidget {
  const NetraEntryTile(
    this.entry, {
    Key? key,
    required this.instance,
  }) : super(key: key);

  final NetraEntry entry;
  final Netra instance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final entry = this.entry;

    final Color? alert = entry.isProblem
        ? entry is PlainNetraEntry && entry.level == NetraLevel.warning
            ? NetraColors.of(context).warning
            : colors.error
        : null;

    final String tag;
    final String title;
    final List<String> details;
    String? status;
    Color? statusColor;
    if (entry is NetworkNetraEntry) {
      final uri = Uri.tryParse(entry.request.url);
      final code = entry.response.statusCode;
      tag = entry.request.method.toUpperCase();
      title = uri == null || uri.path.isEmpty
          ? entry.request.url
          : uri.hasQuery
              ? '${uri.path}?${uri.query}'
              : uri.path;
      status = code?.toString() ?? (entry.isProblem ? 'ERR' : null);
      statusColor = alert ??
          (entry.isSuccess
              ? NetraColors.of(context).success
              : colors.onSurfaceVariant);
      details = [
        if (code == null) entry.response.error ?? instance.strings.noResponse,
        if (entry.hasDuration) entry.asReadableDuration,
        if (entry.asReadableSize != null) entry.asReadableSize!,
        if (uri != null && uri.host.isNotEmpty) uri.host,
      ];
    } else if (entry is PlainNetraEntry) {
      tag = switch (entry.level) {
        NetraLevel.debug => 'DEBUG',
        NetraLevel.info => 'LOG',
        NetraLevel.warning => 'WARN',
        NetraLevel.error => 'ERROR',
      };
      title = entry.message;
      details = [if (entry.source != null) entry.source!];
    } else if (entry is DatabaseNetraEntry) {
      tag = 'DB';
      title = '${entry.target} = ${entry.value}';
      details = [entry.source];
    } else if (entry is NavigatorNetraEntry) {
      final isPop = entry.action == NavigationAction.pop;
      final from = isPop ? entry.routeName : entry.previousRouteName;
      tag = 'NAV';
      title =
          isPop ? entry.previousRouteName ?? entry.routeName : entry.routeName;
      details = [
        from == null ? entry.action.name : '${entry.action.name} from $from',
      ];
    } else {
      tag = 'LOG';
      title = entry.contents.join(' ');
      details = const [];
    }

    final small = theme.textTheme.bodySmall!.copyWith(
      color: colors.onSurfaceVariant,
      fontFeatures: netraTabular,
    );
    final isLarge = MediaQuery.textScalerOf(context).scale(10) > 13;
    final tagText = Text(
      tag,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: small.copyWith(
        color: entry is PlainNetraEntry ? alert : null,
        letterSpacing: 0,
        fontWeight: FontWeight.w700,
      ),
    );
    final detailsText = Text(
      [entry.timeFormatted, ...details].join(' · '),
      // The server's name comes last, so that is what a narrow screen cuts
      // off.
      maxLines: isLarge ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: small,
    );

    return MergeSemantics(
      child: InkWell(
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => NetraEntryDetailsScreen(entry, instance: instance),
            settings: const RouteSettings(name: '/netra_entry_details'),
          ),
        ),
        onLongPress: () => netraCopy(context, instance, '$entry'),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: colors.outlineVariant, width: 0),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NetraIconSeat(NetraIcon.of(entry)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        // Only the start fits, so don't lay out all of it.
                        title.length > 300 ? title.substring(0, 300) : title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium!.copyWith(
                          color: colors.onSurface,
                          height: 20 / 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Large text needs the whole width for each.
                      if (isLarge) ...[
                        tagText,
                        detailsText,
                      ] else
                        Row(
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 96),
                              child: tagText,
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: detailsText),
                          ],
                        ),
                    ],
                  ),
                ),
                if (status != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    status,
                    style: theme.textTheme.bodyMedium!.copyWith(
                      color: statusColor,
                      height: 20 / 14,
                      fontWeight: FontWeight.w700,
                      fontFeatures: netraTabular,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
