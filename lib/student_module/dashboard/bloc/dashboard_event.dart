part of 'dashboard_bloc.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

class DashboardStarted extends DashboardEvent {
  const DashboardStarted();
}

class DashboardTabChanged extends DashboardEvent {
  const DashboardTabChanged(this.index);
  final int index;

  @override
  List<Object?> get props => [index];
}

class DashboardMenuSelected extends DashboardEvent {
  const DashboardMenuSelected(this.item);
  final DashboardMenu item;

  @override
  List<Object?> get props => [item];
}

class DashboardRouteRequested extends DashboardEvent {
  const DashboardRouteRequested(this.route);
  final String route;

  @override
  List<Object?> get props => [route];
}

class DashboardLogoutConfirmed extends DashboardEvent {
  const DashboardLogoutConfirmed();
}

/// Loads live/upcoming classes and upcoming events for the Home tab.
class DashboardHomeRefreshed extends DashboardEvent {
  const DashboardHomeRefreshed();
}