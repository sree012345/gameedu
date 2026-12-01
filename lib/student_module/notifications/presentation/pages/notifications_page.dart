import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../data/models/app_notification.dart';
import '../bloc/notifications_bloc.dart';
import '../utils/notification_formatters.dart';
import '../widgets/notification_filter_chips.dart';
import '../widgets/notification_tile.dart';
import '../widgets/notifications_header.dart';

/// Push this page. It creates its own bloc from your service locator.
///
/// Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsPage()));
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({
    super.key,
    this.onNotificationTap,
    this.enableDummySeed = kDebugMode,
  });

  /// Use this for deep-linking (open event / class / community...).
  final void Function(AppNotification notification)? onNotificationTap;

  /// Long-press the title (or tap the empty-state button) to upload dummy data.
  final bool enableDummySeed;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<NotificationsBloc>(
      create: (_) =>
          GetIt.instance<NotificationsBloc>()..add(const NotificationsStarted()),
      child: _NotificationsView(
        onNotificationTap: onNotificationTap,
        enableDummySeed: enableDummySeed,
      ),
    );
  }
}

class _NotificationsView extends StatelessWidget {
  const _NotificationsView({
    required this.onNotificationTap,
    required this.enableDummySeed,
  });

  final void Function(AppNotification notification)? onNotificationTap;
  final bool enableDummySeed;

  static const _navy = Color(0xFF0D1B4B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FF),
      body: BlocListener<NotificationsBloc, NotificationsState>(
        listenWhen: (p, c) =>
            c.errorMessage != null && p.errorMessage != c.errorMessage,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        },
        child: Column(
          children: [
            NotificationsHeader(
              onTitleLongPress: enableDummySeed
                  ? () => context
                      .read<NotificationsBloc>()
                      .add(const NotificationsSeedRequested())
                  : null,
            ),
            Expanded(
              child: BlocBuilder<NotificationsBloc, NotificationsState>(
                builder: (context, state) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                        child: NotificationFilterChips(
                          selected: state.filter,
                          unreadCount: state.unreadCount,
                          onChanged: (f) => context
                              .read<NotificationsBloc>()
                              .add(NotificationsFilterChanged(f)),
                        ),
                      ),
                      Expanded(child: _body(context, state)),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, NotificationsState state) {
    if (state.status == NotificationsStatus.loading ||
        state.status == NotificationsStatus.initial) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == NotificationsStatus.failure && state.items.isEmpty) {
      return Center(
        child: TextButton(
          onPressed: () => context
              .read<NotificationsBloc>()
              .add(const NotificationsStarted()),
          child: const Text('Something went wrong. Tap to retry'),
        ),
      );
    }

    final sections = groupNotifications(state.visibleItems);

    if (sections.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.notifications_off_outlined,
                size: 56, color: Color(0xFF9CA3AF)),
            const SizedBox(height: 12),
            Text(
              state.filter == NotificationsFilter.unread
                  ? 'No unread notifications'
                  : 'No notifications yet',
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 16),
            ),
            if (enableDummySeed && state.filter == NotificationsFilter.all) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: state.isSeeding
                    ? null
                    : () => context
                        .read<NotificationsBloc>()
                        .add(const NotificationsSeedRequested()),
                child: Text(
                    state.isSeeding ? 'Uploading...' : 'Add dummy notifications'),
              ),
            ],
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        for (final section in sections) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
            child: Text(
              section.label,
              style: const TextStyle(
                color: _navy,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final n in section.items)
            NotificationTile(
              notification: n,
              onTap: () {
                if (!n.isRead) {
                  context.read<NotificationsBloc>().add(NotificationRead(n.id));
                }
                onNotificationTap?.call(n);
              },
            ),
        ],
      ],
    );
  }
}
