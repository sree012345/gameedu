part of 'dashboard_bloc.dart';

enum DashboardStatus { initial, loading, loaded, loggingOut, loggedOut }

enum DashboardMenu {
  home,
  courses,
  events,
  profile,
  myLearning,
  chat,
  faq,
  contactUs,
}

class DashboardTab {
  DashboardTab._();
  static const int home = 0;
  static const int courses = 1;
  static const int events = 2;
  static const int community = 3;
  static const int profile = 4;
  static const int count = 5;
}

class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.user,
    this.tabIndex = 0,
    this.selectedMenu = DashboardMenu.home,
    this.unreadCount = 0, // ADD
    this.route,
    this.message,
    this.activeClasses = const [],
    this.upcomingEvents = const [],
    this.homeLoading = false,
  });

  final DashboardStatus status;
  final DashboardUser? user;
  final int tabIndex;
  final DashboardMenu selectedMenu;
  final int unreadCount; // ADD: unread chat/community messages
  final String? route;
  final String? message;
  final List<ClassItem> activeClasses;
  final List<EventItem> upcomingEvents;
  final bool homeLoading;

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardUser? user,
    int? tabIndex,
    DashboardMenu? selectedMenu,
    int? unreadCount, // ADD
    String? route,
    bool clearRoute = false,
    String? message,
    bool clearMessage = false,
    List<ClassItem>? activeClasses,
    List<EventItem>? upcomingEvents,
    bool? homeLoading,
  }) {
    return DashboardState(
      status: status ?? this.status,
      user: user ?? this.user,
      tabIndex: tabIndex ?? this.tabIndex,
      selectedMenu: selectedMenu ?? this.selectedMenu,
      unreadCount: unreadCount ?? this.unreadCount, // ADD
      route: clearRoute ? null : (route ?? this.route),
      message: clearMessage ? null : (message ?? this.message),
      activeClasses: activeClasses ?? this.activeClasses,
      upcomingEvents: upcomingEvents ?? this.upcomingEvents,
      homeLoading: homeLoading ?? this.homeLoading,
    );
  }

  @override
  List<Object?> get props => [
        status,
        user,
        tabIndex,
        selectedMenu,
        unreadCount, // ADD
        route,
        message,
        activeClasses,
        upcomingEvents,
        homeLoading,
      ];
}