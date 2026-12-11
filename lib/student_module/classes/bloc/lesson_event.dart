part of 'lesson_bloc.dart';

sealed class LessonEvent extends Equatable {
  const LessonEvent();

  @override
  List<Object?> get props => [];
}

/// Load the study materials of the lesson.
final class LessonStarted extends LessonEvent {
  const LessonStarted();
}

/// One video reached the end.
final class LessonVideoWatched extends LessonEvent {
  const LessonVideoWatched(this.videoId);

  final String videoId;

  @override
  List<Object?> get props => [videoId];
}