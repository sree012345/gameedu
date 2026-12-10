part of 'classes_bloc.dart';

enum ClassesStatus {
  loading,
  loaded,
  failure,
}

enum ClassesView {
  all,
  mine,
}

final class ClassesState extends Equatable {
  const ClassesState({
    this.status = ClassesStatus.loading,
    this.items = const [],
    this.view = ClassesView.all,
    this.query = '',
    this.topic,
    this.refreshing = false,
    this.error,
    this.registeredIds = const {},
    this.registeringId,
    this.registerError,
  });

  final ClassesStatus status;
  final List<ClassItem> items;
  final ClassesView view;
  final String query;
  final String? topic;
  final bool refreshing;
  final String? error;

  /// Ids of the classes this student is registered for.
  final Set<String> registeredIds;

  /// Class being registered right now (shows the spinner in the popup).
  final String? registeringId;

  /// Error shown inside the registration popup.
  final String? registerError;

  bool isRegistered(String classId) => registeredIds.contains(classId);

  // ─────────────────────────────────────
  // All classes
  // General + student's college classes
  // ─────────────────────────────────────

  List<ClassItem> get allClasses => items;

  // ─────────────────────────────────────
  // My classes
  // Only student's college classes
  // ─────────────────────────────────────

  List<ClassItem> get myClasses {
    return items
        .where((item) => item.isCollegeClass)
        .toList();
  }

  // ─────────────────────────────────────
  // Classes based on selected tab
  // ─────────────────────────────────────

  List<ClassItem> get currentClasses {
    return view == ClassesView.mine
        ? myClasses
        : allClasses;
  }

  // ─────────────────────────────────────
  // Available topics based on selected tab
  // ─────────────────────────────────────

  List<String> get topics {
    final result = {
      for (final item in currentClasses)
        if (item.topic.isNotEmpty) item.topic,
    }.toList();

    result.sort();

    return result;
  }

  // ─────────────────────────────────────
  // Search and topic filtering
  // ─────────────────────────────────────

  List<ClassItem> get visible {
    final q = query.trim().toLowerCase();

    return currentClasses.where((item) {
      // Topic filter
      final matchesTopic =
          topic == null ||
          topic!.isEmpty ||
          item.topic == topic;

      // Search filter
      final matchesSearch =
          q.isEmpty ||
          item.title.toLowerCase().contains(q) ||
          item.topicLabel.toLowerCase().contains(q) ||
          item.mentorName.toLowerCase().contains(q) ||
          item.description.toLowerCase().contains(q);

      return matchesTopic && matchesSearch;
    }).toList();
  }

  // ─────────────────────────────────────
  // Class counts
  // ─────────────────────────────────────

  int get allClassesCount => allClasses.length;

  int get myClassesCount => myClasses.length;

  int get visibleCount => visible.length;

  // ─────────────────────────────────────
  // Loading helpers
  // ─────────────────────────────────────

  bool get isLoading => status == ClassesStatus.loading;

  bool get isLoaded => status == ClassesStatus.loaded;

  bool get isFailure => status == ClassesStatus.failure;

  // ─────────────────────────────────────
  // CopyWith
  // ─────────────────────────────────────

  ClassesState copyWith({
    ClassesStatus? status,
    List<ClassItem>? items,
    ClassesView? view,
    String? query,
    String? topic,
    bool? refreshing,
    String? error,
    Set<String>? registeredIds,
    String? registeringId,
    String? registerError,
    bool clearTopic = false,
    bool clearError = false,
    bool clearRegistering = false,
    bool clearRegisterError = false,
  }) {
    return ClassesState(
      status: status ?? this.status,
      items: items ?? this.items,
      view: view ?? this.view,
      query: query ?? this.query,
      topic: clearTopic ? null : topic ?? this.topic,
      refreshing: refreshing ?? this.refreshing,
      error: clearError ? null : error ?? this.error,
      registeredIds: registeredIds ?? this.registeredIds,
      registeringId:
          clearRegistering ? null : registeringId ?? this.registeringId,
      registerError:
          clearRegisterError ? null : registerError ?? this.registerError,
    );
  }

  // ─────────────────────────────────────
  // Equatable
  // ─────────────────────────────────────

  @override
  List<Object?> get props => [
    status,
    items,
    view,
    query,
    topic,
    refreshing,
    error,
    registeredIds,
    registeringId,
    registerError,
  ];
}