import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/core/enum/dashboard_tap_enum.dart';
import 'package:game_edu/student_module/classes/models/class_item.dart';
import 'package:game_edu/student_module/events/models/event_item.dart';

import '../models/dashboard_user.dart';
import '../services/dashboard_service.dart';
import '../services/home_service.dart';


part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({
    required DashboardService service,
    required HomeService homeService,
  }) : _service = service,
       _homeService = homeService,
       super(const DashboardState()) {
    on<DashboardStarted>(_onStarted);
    on<DashboardHomeRefreshed>(_onHomeRefreshed);
    on<DashboardLogoutConfirmed>(_onLogoutConfirmed);
    on<DashboardRouteRequested>((event, emit) => _go(emit, event.route));
    on<DashboardTabChanged>((event, emit) => _go(emit, event.tab.route));
  }

  final DashboardService _service;
  final HomeService _homeService;

  void _go(Emitter<DashboardState> emit, String route) {
    emit(state.copyWith(route: route));
    emit(state.copyWith(clearRoute: true));
  }

  Future<void> _onStarted(DashboardStarted event, Emitter<DashboardState> emit) async {
    emit(state.copyWith(status: DashboardStatus.loading));
    try {
      final user = await _service.loadUser();
      if (emit.isDone) return;
      if (user == null) {
        emit(state.copyWith(status: DashboardStatus.loggedOut));
        return;
      }
      emit(state.copyWith(status: DashboardStatus.loaded, user: user));
      add(const DashboardHomeRefreshed());
    } catch (_) {
      if (!emit.isDone) emit(state.copyWith(status: DashboardStatus.loaded));
    }
  }

  Future<void> _onHomeRefreshed(
    DashboardHomeRefreshed event, Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(homeLoading: true));
    try {
      final college = state.user?.college ?? '';
      final (classes, events) = await (
        _homeService.loadActiveClasses(college),
        _homeService.loadUpcomingEvents(limit: 2),
      ).wait;
      if (emit.isDone) return;
      emit(state.copyWith(activeClasses: classes, upcomingEvents: events, homeLoading: false));
    } catch (_) {
      if (!emit.isDone) emit(state.copyWith(homeLoading: false));
    }
  }

  Future<void> _onLogoutConfirmed(
    DashboardLogoutConfirmed event, Emitter<DashboardState> emit,
  ) async {
    if (state.status == DashboardStatus.loggingOut) return;
    emit(state.copyWith(status: DashboardStatus.loggingOut));
    try {
      await _service.signOut();
      if (!emit.isDone) emit(state.copyWith(status: DashboardStatus.loggedOut));
    } catch (_) {
      if (emit.isDone) return;
      emit(state.copyWith(
        status: DashboardStatus.loaded,
        message: 'Could not log out. Please try again.',
      ));
      emit(state.copyWith(clearMessage: true));
    }
  }
}
