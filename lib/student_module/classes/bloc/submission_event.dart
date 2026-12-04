part of 'submission_bloc.dart';
sealed class SubmissionEvent extends Equatable {
  const SubmissionEvent();

  @override
  List<Object?> get props => [];
}

final class SubmissionStarted extends SubmissionEvent {
  const SubmissionStarted();
}

final class SubmissionFileSelected extends SubmissionEvent {
  const SubmissionFileSelected(this.work);
  final PickedWork work;

  @override
  List<Object?> get props => [work];
}

final class SubmissionRequested extends SubmissionEvent {
  const SubmissionRequested();
}

final class _SubmissionChanged extends SubmissionEvent {
  const _SubmissionChanged(this.submission);
  final AssignmentSubmission? submission;

  @override
  List<Object?> get props => [submission];
}

final class _ResultChanged extends SubmissionEvent {
  const _ResultChanged(this.result);
  final TeacherResult? result;

  @override
  List<Object?> get props => [result];
}

final class _WatchFailed extends SubmissionEvent {
  const _WatchFailed({required this.isResult});
  final bool isResult;

  @override
  List<Object?> get props => [isResult];
}