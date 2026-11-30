import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/core/routes/router_path.dart';
import 'package:game_edu/student_module/classes/models/class_item.dart';
import 'package:game_edu/student_module/events/models/event_item.dart';
import '../models/dashboard_user.dart';
import '../services/dashboard_service.dart';
import '../services/home_service.dart';
part 'dashboard_event.dart';
part 'dashboard_state.dart';

/// Drives the dashboard, bottom navigation and the left menu.
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({
    required DashboardService service,
    required HomeService homeService,
  })  : _service = service,
        _homeService = homeService,
        super(const DashboardState()) {
    on<DashboardStarted>(_onStarted);
    on<DashboardTabChanged>(_onTabChanged);
    on<DashboardMenuSelected>(_onMenuSelected);
    on<DashboardRouteRequested>((e, emit) => _go(emit, e.route));
    on<DashboardLogoutConfirmed>(_onLogoutConfirmed);
    on<DashboardHomeRefreshed>(_onHomeRefreshed);
  }

  final DashboardService _service;
  final HomeService _homeService;

  Future<void> _onStarted(
    DashboardStarted event,
    Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(status: DashboardStatus.loading));
    try {
      final user = await _service.loadUser();
      if (emit.isDone) return;

      if (user == null) {
        // Session lost -> back to login.
        emit(state.copyWith(status: DashboardStatus.loggedOut));
        return;
      }
      emit(state.copyWith(status: DashboardStatus.loaded, user: user));
      add(const DashboardHomeRefreshed());
    } catch (_) {
      if (emit.isDone) return;
      emit(state.copyWith(status: DashboardStatus.loaded));
    }
  }

  Future<void> _onHomeRefreshed(
    DashboardHomeRefreshed event,
    Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(homeLoading: true));
    try {
      final college = state.user?.college ?? '';
      final results = await Future.wait([
        _homeService.loadActiveClasses(college),
        _homeService.loadUpcomingEvents(limit: 2),
      ]);
      if (emit.isDone) return;
      emit(state.copyWith(
        activeClasses: results[0] as List<ClassItem>,
        upcomingEvents: results[1] as List<EventItem>,
        homeLoading: false,
      ));
    } catch (_) {
      if (emit.isDone) return;
      emit(state.copyWith(homeLoading: false));
    }
  }

  void _onTabChanged(DashboardTabChanged event, Emitter<DashboardState> emit) {
    if (event.index < 0 || event.index >= DashboardTab.count) return;
    emit(state.copyWith(tabIndex: event.index));
  }

  void _onMenuSelected(
    DashboardMenuSelected event,
    Emitter<DashboardState> emit,
  ) {
    switch (event.item) {
      // Items that live in the bottom navigation -> just switch the tab
      case DashboardMenu.home:
        emit(state.copyWith(tabIndex: DashboardTab.home));
      case DashboardMenu.courses:
        emit(state.copyWith(tabIndex: DashboardTab.courses));
      case DashboardMenu.events:
        emit(state.copyWith(tabIndex: DashboardTab.events));
      case DashboardMenu.profile:
        emit(state.copyWith(tabIndex: DashboardTab.profile));
      // Everything else opens its own screen
      case DashboardMenu.myLearning:
        _go(emit, RouterPath.myLearning);
      case DashboardMenu.chat:
        emit(state.copyWith(tabIndex: DashboardTab.community));
      case DashboardMenu.faq:
        _go(emit, RouterPath.faq);
      case DashboardMenu.contactUs:
        _go(emit, RouterPath.contactUs);
    }
  }

  Future<void> _onLogoutConfirmed(
    DashboardLogoutConfirmed event,
    Emitter<DashboardState> emit,
  ) async {
    if (state.status == DashboardStatus.loggingOut) return;

    emit(state.copyWith(status: DashboardStatus.loggingOut));
    try {
      await _service.signOut();
      if (emit.isDone) return;
      emit(state.copyWith(status: DashboardStatus.loggedOut));
    } catch (_) {
      if (emit.isDone) return;
      emit(state.copyWith(status: DashboardStatus.loaded));
      _showMessage(emit, 'Could not log out. Please try again.');
    }
  }

  // ───────────── one-shot helpers ─────────────

  void _go(Emitter<DashboardState> emit, String route) {
    emit(state.copyWith(route: route));
    emit(state.copyWith(clearRoute: true));
  }

  void _showMessage(Emitter<DashboardState> emit, String message) {
    emit(state.copyWith(message: message));
    emit(state.copyWith(clearMessage: true));
  }
}