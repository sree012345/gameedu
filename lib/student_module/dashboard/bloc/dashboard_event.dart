part of 'dashboard_bloc.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

class DashboardStarted extends DashboardEvent {
  const DashboardStarted();
}

class DashboardHomeRefreshed extends DashboardEvent {
  const DashboardHomeRefreshed();
}

class DashboardLogoutConfirmed extends DashboardEvent {
  const DashboardLogoutConfirmed();
}

class DashboardTabChanged extends DashboardEvent {
  const DashboardTabChanged(this.tab);
  final DashboardTab tab;

  @override
  List<Object?> get props => [tab];
}

class DashboardRouteRequested extends DashboardEvent {
  const DashboardRouteRequested(this.route);
  final String route;

  @override
  List<Object?> get props => [route];
}
