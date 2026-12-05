import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/event_item.dart';
import '../services/events_service.dart';

part 'events_event.dart';
part 'events_state.dart';

class EventsBloc extends Bloc<EventsEvent, EventsState> {
  EventsBloc({required EventsService service})
      : _service = service,
        super(const EventsState()) {
    on<EventsStarted>(
      (event, emit) => _load(emit, showLoader: true),
    );

    on<EventsRefreshed>(
      (event, emit) => _load(emit, showLoader: false),
    );

    on<EventsSearchChanged>(_onSearch);
    on<EventsLoadMore>(_onLoadMore);
    on<EventRegisterConfirmed>(_onRegister);
  }

  static const int _pageSize = 10;

  final EventsService _service;

  DocumentSnapshot<Map<String, dynamic>>? _cursor;

  int _searchToken = 0;

  // --------------------------------------------------
  // Initial loading and refresh
  // --------------------------------------------------

  Future<void> _load(
    Emitter<EventsState> emit, {
    required bool showLoader,
  }) async {
    final token = ++_searchToken;
    final query = state.query;

    _cursor = null;

    emit(
      state.copyWith(
        status: showLoader && state.events.isEmpty
            ? EventsStatus.loading
            : state.status,
        refreshing: !showLoader,
        searching: false,
        loadingMore: false,
        hasMore: false,
        clearError: true,
      ),
    );

    try {
      final results = await Future.wait<Object>([
        _service.fetchEventsPage(
          query: query,
          limit: _pageSize,
        ),
        _service.fetchRegisteredEventIds(),
      ]);

      if (emit.isDone) return;

      final page = results[0] as EventsPage;
      final registered = results[1] as Set<String>;

      // Preserve registration information even when
      // another search has started.
      if (token != _searchToken) {
        emit(
          state.copyWith(
            registeredIds: {
              ...state.registeredIds,
              ...registered,
            },
          ),
        );
        return;
      }

      _cursor = page.lastDoc;

      emit(
        state.copyWith(
          status: EventsStatus.loaded,
          events: page.items,
          registeredIds: {
            ...state.registeredIds,
            ...registered,
          },
          hasMore: page.hasMore,
          searching: false,
          refreshing: false,
          loadingMore: false,
          clearError: true,
        ),
      );
    } on EventsFailure catch (e) {
      if (emit.isDone || token != _searchToken) {
        return;
      }

      emit(
        state.copyWith(
          status: state.events.isEmpty
              ? EventsStatus.failure
              : EventsStatus.loaded,
          refreshing: false,
          searching: false,
          loadingMore: false,
          error: e.message,
        ),
      );
    }
  }

  // --------------------------------------------------
  // Search events
  // --------------------------------------------------

Future<void> _onSearch(
  EventsSearchChanged event,
  Emitter<EventsState> emit,
) async {
  final token = ++_searchToken;
  final query = event.query.trim();

  _cursor = null;

  // Show center loader immediately.
  emit(
    state.copyWith(
      query: query,
      searching: true,
      loadingMore: false,
      refreshing: false,
      hasMore: false,
      clearError: true,
    ),
  );

  // Debounce.
  await Future<void>.delayed(
    const Duration(milliseconds: 400),
  );

  // Ignore previous search requests.
  if (token != _searchToken || emit.isDone) {
    return;
  }

  try {
    final page = await _service.fetchEventsPage(
      query: query,
      limit: _pageSize,
    );

    if (token != _searchToken || emit.isDone) {
      return;
    }

    _cursor = page.lastDoc;

    // Hide loader and display results.
    emit(
      state.copyWith(
        status: EventsStatus.loaded,
        events: page.items,
        hasMore: page.hasMore,
        searching: false,
        refreshing: false,
        loadingMore: false,
        clearError: true,
      ),
    );
  } on EventsFailure catch (e) {
    if (token != _searchToken || emit.isDone) {
      return;
    }

    // Hide loader on failure.
    emit(
      state.copyWith(
        status: EventsStatus.failure,
        searching: false,
        refreshing: false,
        loadingMore: false,
        error: e.message,
      ),
    );

    _showMessage(emit, e.message);
  }
}

  // --------------------------------------------------
  // Pagination
  // --------------------------------------------------

  Future<void> _onLoadMore(
    EventsLoadMore event,
    Emitter<EventsState> emit,
  ) async {
    final cursor = _cursor;

    if (cursor == null ||
        !state.hasMore ||
        state.loadingMore ||
        state.searching ||
        state.refreshing ||
        state.status != EventsStatus.loaded) {
      return;
    }

    final token = _searchToken;
    final query = state.query;

    emit(
      state.copyWith(
        loadingMore: true,
      ),
    );

    try {
      final page = await _service.fetchEventsPage(
        query: query,
        startAfter: cursor,
        limit: _pageSize,
      );

      if (emit.isDone || token != _searchToken) {
        return;
      }

      _cursor = page.lastDoc ?? cursor;

      final knownIds = state.events
          .map((event) => event.id)
          .toSet();

      emit(
        state.copyWith(
          events: [
            ...state.events,
            ...page.items.where(
              (event) => !knownIds.contains(event.id),
            ),
          ],
          hasMore: page.hasMore,
          loadingMore: false,
        ),
      );
    } on EventsFailure catch (e) {
      if (emit.isDone || token != _searchToken) {
        return;
      }

      emit(
        state.copyWith(
          loadingMore: false,
        ),
      );

      _showMessage(emit, e.message);
    }
  }

  // --------------------------------------------------
  // Register event
  // --------------------------------------------------

  Future<void> _onRegister(
    EventRegisterConfirmed event,
    Emitter<EventsState> emit,
  ) async {
    if (state.registeringId != null) return;

    final matches = state.events.where(
      (item) => item.id == event.eventId,
    );

    if (matches.isEmpty) return;

    final item = matches.first;

    if (state.isRegistered(item.id)) return;

    if (!item.isRegistrationOpen(DateTime.now())) {
      _showMessage(
        emit,
        'Registration is closed for this event',
      );
      return;
    }

    emit(
      state.copyWith(
        registeringId: item.id,
      ),
    );

    try {
      await _service.register(item);

      if (emit.isDone) return;

      emit(
        state.copyWith(
          registeredIds: {
            ...state.registeredIds,
            item.id,
          },
          clearRegistering: true,
        ),
      );

      _showMessage(
        emit,
        'You are registered for "${item.title}"',
      );
    } on EventsFailure catch (e) {
      if (emit.isDone) return;

      emit(
        state.copyWith(
          clearRegistering: true,
        ),
      );

      _showMessage(emit, e.message);
    }
  }

  // --------------------------------------------------
  // Snackbar message
  // --------------------------------------------------

  void _showMessage(
    Emitter<EventsState> emit,
    String message,
  ) {
    if (emit.isDone) return;

    emit(
      state.copyWith(
        message: message,
      ),
    );

    emit(
      state.copyWith(
        clearMessage: true,
      ),
    );
  }
}