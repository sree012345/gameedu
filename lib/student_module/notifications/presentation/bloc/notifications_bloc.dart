import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/app_notification.dart';
import '../../data/services/notifications_service.dart';

part 'notifications_event.dart';
part 'notifications_state.dart';

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({required NotificationsService service})
      : _service = service,
        super(const NotificationsState()) {
    on<NotificationsStarted>(_onStarted);
    on<NotificationsFilterChanged>(
      (e, emit) => emit(state.copyWith(filter: e.filter)),
    );
    on<NotificationRead>(_onRead);
    on<NotificationsAllRead>(_onAllRead);
    on<NotificationsSeedRequested>(_onSeed);
  }

  final NotificationsService _service;

  Future<void> _onStarted(
    NotificationsStarted event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(state.copyWith(status: NotificationsStatus.loading));
    await emit.forEach<List<AppNotification>>(
      _service.watchNotifications(),
      onData: (list) =>
          state.copyWith(status: NotificationsStatus.success, items: list),
      onError: (e, _) => state.copyWith(
        status: NotificationsStatus.failure,
        errorMessage: e.toString(),
      ),
    );
  }

  Future<void> _onRead(
    NotificationRead event,
    Emitter<NotificationsState> emit,
  ) async {
    try {
      await _service.markAsRead(event.id);
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onAllRead(
    NotificationsAllRead event,
    Emitter<NotificationsState> emit,
  ) async {
    try {
      await _service.markAllAsRead();
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> _onSeed(
    NotificationsSeedRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(state.copyWith(isSeeding: true));
    try {
      await _service.seedDummyNotifications();
      emit(state.copyWith(isSeeding: false));
    } catch (e) {
      emit(state.copyWith(isSeeding: false, errorMessage: e.toString()));
    }
  }
}
