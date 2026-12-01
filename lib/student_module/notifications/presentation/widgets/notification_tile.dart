import 'package:flutter/material.dart';

import '../../data/models/app_notification.dart';
import '../utils/notification_formatters.dart';

class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.notification, this.onTap});

  final AppNotification notification;
  final VoidCallback? onTap;

  static const _blue = Color(0xFF0B5FFF);
  static const _lightBlue = Color(0xFFE6EEFF);
  static const _navy = Color(0xFF0D1B4B);
  static const _grey = Color(0xFF6B7280);

  IconData get _icon {
    switch (notification.type) {
      case NotificationType.assignment:
        return Icons.description_outlined;
      case NotificationType.event:
        return Icons.calendar_today_outlined;
      case NotificationType.classNotes:
        return Icons.menu_book_outlined;
      case NotificationType.community:
        return Icons.groups_outlined;
      case NotificationType.general:
        return Icons.notifications_none_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140B5FFF),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: _lightBlue,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(_icon, color: _blue, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: const TextStyle(
                          color: _navy,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        notification.body,
                        style: const TextStyle(color: _grey, fontSize: 14.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      notificationTimeLabel(notification.createdAt),
                      style: const TextStyle(color: _grey, fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    if (!notification.isRead)
                      Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(
                          color: _blue,
                          shape: BoxShape.circle,
                        ),
                      )
                    else
                      const SizedBox(height: 12),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
