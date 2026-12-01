import '../../data/models/app_notification.dart';

class NotificationSection {
  NotificationSection(this.label, this.items);
  final String label;
  final List<AppNotification> items;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Groups (already sorted) notifications into Today / Yesterday / Earlier.
List<NotificationSection> groupNotifications(List<AppNotification> items) {
  final now = DateTime.now();
  final yesterday = now.subtract(const Duration(days: 1));
  final today = <AppNotification>[];
  final yest = <AppNotification>[];
  final earlier = <AppNotification>[];

  for (final n in items) {
    if (_sameDay(n.createdAt, now)) {
      today.add(n);
    } else if (_sameDay(n.createdAt, yesterday)) {
      yest.add(n);
    } else {
      earlier.add(n);
    }
  }

  return [
    if (today.isNotEmpty) NotificationSection('Today', today),
    if (yest.isNotEmpty) NotificationSection('Yesterday', yest),
    if (earlier.isNotEmpty) NotificationSection('Earlier', earlier),
  ];
}

/// "10 min ago", "1 hr ago" for recent ones, otherwise "4:15 PM".
String notificationTimeLabel(DateTime t) {
  final now = DateTime.now();
  final diff = now.difference(t);

  if (_sameDay(t, now) && !diff.isNegative) {
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    return '${diff.inHours} hr ago';
  }

  final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  final suffix = t.hour >= 12 ? 'PM' : 'AM';
  return '$hour12:$minute $suffix';
}
