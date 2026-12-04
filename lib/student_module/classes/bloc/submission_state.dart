part of 'submission_bloc.dart';

enum SubmissionLoad { loading, ready, failure }

final class SubmissionState extends Equatable {
  const SubmissionState({
    this.load = SubmissionLoad.loading,
    this.submission,
    this.result,
    this.selected,
    this.uploading = false,
    this.progress = 0,
    this.uploadError,
    this.resultFailed = false,
  });

  final SubmissionLoad load;
  final AssignmentSubmission? submission;
  final TeacherResult? result;

  /// Kept after a failed upload so the student can retry.
  final PickedWork? selected;
  final bool uploading;
  final double progress;
  final String? uploadError;
  final bool resultFailed;

  bool get isSubmitted => submission != null || result != null;
  bool get canSubmit =>
      load == SubmissionLoad.ready &&
      !isSubmitted &&
      !uploading &&
      selected != null;

  String get statusLabel {
    if (result != null) return 'Result Published';
    if (submission != null) return 'Submitted – Waiting for Result';
    if (uploading) return 'Uploading…';
    if (load == SubmissionLoad.loading) return 'Checking status…';
    if (load == SubmissionLoad.failure) return 'Status unavailable';
    return 'Not Submitted';
  }

  SubmissionState copyWith({
    SubmissionLoad? load,
    AssignmentSubmission? submission,
    TeacherResult? result,
    PickedWork? selected,
    bool? uploading,
    double? progress,
    String? uploadError,
    bool? resultFailed,
    bool clearSubmission = false,
    bool clearResult = false,
    bool clearError = false,
  }) {
    return SubmissionState(
      load: load ?? this.load,
      submission: clearSubmission ? null : (submission ?? this.submission),
      result: clearResult ? null : (result ?? this.result),
      selected: selected ?? this.selected,
      uploading: uploading ?? this.uploading,
      progress: progress ?? this.progress,
      uploadError: clearError ? null : (uploadError ?? this.uploadError),
      resultFailed: resultFailed ?? this.resultFailed,
    );
  }

  @override
  List<Object?> get props => [
    load, submission, result, selected, uploading, progress, uploadError,
    resultFailed,
  ];
}