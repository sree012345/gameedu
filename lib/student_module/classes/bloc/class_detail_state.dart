part of 'class_detail_bloc.dart';

enum ClassDetailStatus { loading, loaded, failure }

final class ClassDetailState extends Equatable {
  const ClassDetailState({
    this.status = ClassDetailStatus.loading,
    this.lessons = const [],
    this.userProgress = const ClassProgress(),
    this.error,
  });

  final ClassDetailStatus status;
  final List<Lesson> lessons;

  /// Videos watched + assignment submissions of the logged-in user.
  final ClassProgress userProgress;
  final String? error;

  int get total => lessons.length;

  Set<String> get completedIds => userProgress.completedIds;

  /// true only when the teacher turned the assignment on (isActive == true).
  bool hasAssignment(Lesson lesson) => lesson.hasAssignment;

  /// A class is DONE when its video was watched to the end AND, if it has an
  /// active assignment, the assignment was submitted.
  ///
  /// (To unlock the next class after the video only, ignore the assignment
  ///  here: `return completedIds.contains(lesson.id);`)
  bool isLessonDone(Lesson lesson) {
    if (!completedIds.contains(lesson.id)) return false;
    if (!hasAssignment(lesson)) return true;
    return userProgress.submissions.containsKey(lesson.id);
  }

  /// Only classes that still exist are counted.
  int get completedCount => lessons.where(isLessonDone).length;

  double get progress => total == 0 ? 0 : completedCount / total;
  int get percent => (progress * 100).round();
  bool get isComplete => total > 0 && completedCount == total;

  /// Class 1 is always open. Class N needs class N-1 done.
  bool isUnlocked(int index) {
    if (index <= 0) return true;
    if (index >= lessons.length) return false;
    return isLessonDone(lessons[index - 1]);
  }

  ClassDetailState copyWith({
    ClassDetailStatus? status,
    List<Lesson>? lessons,
    ClassProgress? userProgress,
    String? error,
    bool clearError = false,
  }) {
    return ClassDetailState(
      status: status ?? this.status,
      lessons: lessons ?? this.lessons,
      userProgress: userProgress ?? this.userProgress,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [status, lessons, userProgress, error];
}