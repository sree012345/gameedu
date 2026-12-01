part of 'notifications_bloc.dart';

enum NotificationsStatus { initial, loading, success, failure }

enum NotificationsFilter { all, unread }

class NotificationsState extends Equatable {
  const NotificationsState({
    this.status = NotificationsStatus.initial,
    this.items = const [],
    this.filter = NotificationsFilter.all,
    this.isSeeding = false,
    this.errorMessage,
  });

  final NotificationsStatus status;
  final List<AppNotification> items;
  final NotificationsFilter filter;
  final bool isSeeding;
  final String? errorMessage;

  int get unreadCount => items.where((e) => !e.isRead).length;

  List<AppNotification> get visibleItems => filter == NotificationsFilter.unread
      ? items.where((e) => !e.isRead).toList()
      : items;

  /// errorMessage is intentionally NOT preserved between copies,
  /// so a snackbar shows only once.
  NotificationsState copyWith({
    NotificationsStatus? status,
    List<AppNotification>? items,
    NotificationsFilter? filter,
    bool? isSeeding,
    String? errorMessage,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      items: items ?? this.items,
      filter: filter ?? this.filter,
      isSeeding: isSeeding ?? this.isSeeding,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [status, items, filter, isSeeding, errorMessage];
}
