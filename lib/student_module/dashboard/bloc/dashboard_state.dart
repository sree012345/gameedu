part of 'dashboard_bloc.dart';

enum DashboardStatus { initial, loading, loaded, loggingOut, loggedOut }

class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.user,
    this.unreadCount = 0,
    this.route,
    this.message,
    this.activeClasses = const [],
    this.upcomingEvents = const [],
    this.homeLoading = false,
  });

  final DashboardStatus status;
  final DashboardUser? user;
  final int unreadCount;
  final String? route;
  final String? message;
  final List<ClassItem> activeClasses;
  final List<EventItem> upcomingEvents;
  final bool homeLoading;

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardUser? user,
    int? unreadCount,
    String? route,
    bool clearRoute = false,
    String? message,
    bool clearMessage = false,
    List<ClassItem>? activeClasses,
    List<EventItem>? upcomingEvents,
    bool? homeLoading,
  }) => DashboardState(
    status: status ?? this.status,
    user: user ?? this.user,
    unreadCount: unreadCount ?? this.unreadCount,
    route: clearRoute ? null : route ?? this.route,
    message: clearMessage ? null : message ?? this.message,
    activeClasses: activeClasses ?? this.activeClasses,
    upcomingEvents: upcomingEvents ?? this.upcomingEvents,
    homeLoading: homeLoading ?? this.homeLoading,
  );

  @override
  List<Object?> get props => [
    status, user, unreadCount, route, message, activeClasses, upcomingEvents, homeLoading,
  ];
}
