part of 'notifications_bloc.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();
  @override
  List<Object?> get props => [];
}

/// Start listening to Firestore.
class NotificationsStarted extends NotificationsEvent {
  const NotificationsStarted();
}

class NotificationsFilterChanged extends NotificationsEvent {
  const NotificationsFilterChanged(this.filter);
  final NotificationsFilter filter;
  @override
  List<Object?> get props => [filter];
}

class NotificationRead extends NotificationsEvent {
  const NotificationRead(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class NotificationsAllRead extends NotificationsEvent {
  const NotificationsAllRead();
}

/// Uploads dummy notifications to Firestore (dev only).
class NotificationsSeedRequested extends NotificationsEvent {
  const NotificationsSeedRequested();
}
