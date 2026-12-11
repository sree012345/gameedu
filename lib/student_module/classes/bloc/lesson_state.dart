part of 'lesson_bloc.dart';

enum LessonStatus { loading, loaded, failure }

final class LessonState extends Equatable {
  const LessonState({
    this.status = LessonStatus.loading,
    this.materials = const [],
    this.watchedVideoIds = const {},
    this.videoDone = false,
    this.error,
    this.message,
  });

  final LessonStatus status;
  final List<LessonMaterial> materials;

  /// Ids of the videos watched to the end.
  final Set<String> watchedVideoIds;

  /// ALL videos of this lesson were watched (saved for this user).
  final bool videoDone;
  final String? error;

  /// One-shot snackbar text.
  final String? message;

  LessonState copyWith({
    LessonStatus? status,
    List<LessonMaterial>? materials,
    Set<String>? watchedVideoIds,
    bool? videoDone,
    String? error,
    String? message,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return LessonState(
      status: status ?? this.status,
      materials: materials ?? this.materials,
      watchedVideoIds: watchedVideoIds ?? this.watchedVideoIds,
      videoDone: videoDone ?? this.videoDone,
      error: clearError ? null : (error ?? this.error),
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [
    status,
    materials,
    watchedVideoIds,
    videoDone,
    error,
    message,
  ];
}