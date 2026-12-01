import 'package:flutter/material.dart';

import '../bloc/notifications_bloc.dart';

class NotificationFilterChips extends StatelessWidget {
  const NotificationFilterChips({
    super.key,
    required this.selected,
    required this.unreadCount,
    required this.onChanged,
  });

  final NotificationsFilter selected;
  final int unreadCount;
  final ValueChanged<NotificationsFilter> onChanged;

  static const _blue = Color(0xFF0B5FFF);
  static const _lightBlue = Color(0xFFE6EEFF);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _chip('All', NotificationsFilter.all),
        const SizedBox(width: 12),
        _chip('Unread ($unreadCount)', NotificationsFilter.unread),
      ],
    );
  }

  Widget _chip(String label, NotificationsFilter value) {
    final isSelected = selected == value;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? _blue : _lightBlue,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : _blue,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
