part of 'events_bloc.dart';

enum EventsStatus { loading, loaded, failure }

final class EventsState extends Equatable {
  const EventsState({
    this.status = EventsStatus.loading,
    this.events = const [],
    this.registeredIds = const {},
    this.registeringId,
    this.refreshing = false,
    this.error,
    this.message,
    this.query = '',
    this.searching = false,
    this.loadingMore = false,
    this.hasMore = false,
  });

  final EventsStatus status;
  final List<EventItem> events;

  /// Events this user is registered for.
  final Set<String> registeredIds;

  /// Event whose registration is being saved (button spinner).
  final String? registeringId;
  final bool refreshing;
  final String? error;

  /// One-shot snackbar text.
  final String? message;

  /// Current search text.
  final String query;

  /// A search request is running (thin progress bar under the field).
  final bool searching;

  /// The next page is being fetched (spinner at the list bottom).
  final bool loadingMore;

  /// There may be more pages on the server.
  final bool hasMore;

  bool isRegistered(String eventId) => registeredIds.contains(eventId);

  EventsState copyWith({
    EventsStatus? status,
    List<EventItem>? events,
    Set<String>? registeredIds,
    String? registeringId,
    bool? refreshing,
    String? error,
    String? message,
    String? query,
    bool? searching,
    bool? loadingMore,
    bool? hasMore,
    bool clearRegistering = false,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return EventsState(
      status: status ?? this.status,
      events: events ?? this.events,
      registeredIds: registeredIds ?? this.registeredIds,
      registeringId: clearRegistering
          ? null
          : (registeringId ?? this.registeringId),
      refreshing: refreshing ?? this.refreshing,
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
      query: query ?? this.query,
      searching: searching ?? this.searching,
      loadingMore: loadingMore ?? this.loadingMore,
      hasMore: hasMore ?? this.hasMore,
    );
  }

  @override
  List<Object?> get props => [
    status,
    events,
    registeredIds,
    registeringId,
    refreshing,
    error,
    message,
    query,
    searching,
    loadingMore,
    hasMore,
  ];
}