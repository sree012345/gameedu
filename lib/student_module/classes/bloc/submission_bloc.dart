import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/submission_model.dart';
import '../services/assignment_submission_service.dart';

part 'submission_event.dart';
part 'submission_state.dart';

/// File assignment of one lesson: status, upload and teacher result.
class SubmissionBloc extends Bloc<SubmissionEvent, SubmissionState> {
  SubmissionBloc({
    required AssignmentSubmissionService service,
    required String classId,
    required String lessonId,
  }) : _service = service,
       _classId = classId,
       _lessonId = lessonId,
       super(const SubmissionState()) {
    on<SubmissionStarted>(_onStarted);
    on<SubmissionFileSelected>(_onSelected);
    on<SubmissionRequested>(_onRequested);
    on<_SubmissionChanged>(_onSubmissionChanged);
    on<_ResultChanged>(_onResultChanged);
    on<_WatchFailed>(_onWatchFailed);
  }

  final AssignmentSubmissionService _service;
  final String _classId;
  final String _lessonId;

  StreamSubscription<AssignmentSubmission?>? _submissionSub;
  StreamSubscription<TeacherResult?>? _resultSub;
  Timer? _timeout;

  void _onStarted(SubmissionStarted event, Emitter<SubmissionState> emit) {
    _stopWatching();
    emit(state.copyWith(load: SubmissionLoad.loading, resultFailed: false));

    _timeout = Timer(const Duration(seconds: 15), () {
      add(const _WatchFailed(isResult: false));
    });

    try {
      _submissionSub = _service
          .watchSubmission(_classId, _lessonId)
          .listen(
            (s) => add(_SubmissionChanged(s)),
            onError: (_) => add(const _WatchFailed(isResult: false)),
          );
      _resultSub = _service
          .watchResult(_classId, _lessonId)
          .listen(
            (r) => add(_ResultChanged(r)),
            onError: (_) => add(const _WatchFailed(isResult: true)),
          );
    } on SubmissionFailure {
      add(const _WatchFailed(isResult: false));
    }
  }

  void _onSubmissionChanged(
    _SubmissionChanged event,
    Emitter<SubmissionState> emit,
  ) {
    _timeout?.cancel();
    emit(
      state.copyWith(
        load: SubmissionLoad.ready,
        submission: event.submission,
        clearSubmission: event.submission == null,
      ),
    );
  }

  void _onResultChanged(_ResultChanged event, Emitter<SubmissionState> emit) {
    emit(
      state.copyWith(
        result: event.result,
        clearResult: event.result == null,
        resultFailed: false,
      ),
    );
  }

  void _onWatchFailed(_WatchFailed event, Emitter<SubmissionState> emit) {
    if (event.isResult) {
      emit(state.copyWith(resultFailed: true));
    } else {
      _timeout?.cancel();
      emit(state.copyWith(load: SubmissionLoad.failure));
    }
  }

  void _onSelected(
    SubmissionFileSelected event,
    Emitter<SubmissionState> emit,
  ) {
    if (state.uploading || state.isSubmitted) return;
    emit(state.copyWith(selected: event.work, clearError: true));
  }

  Future<void> _onRequested(
    SubmissionRequested event,
    Emitter<SubmissionState> emit,
  ) async {
    if (!state.canSubmit) return;
    final work = state.selected!;
    emit(state.copyWith(uploading: true, progress: 0, clearError: true));

    try {
      final submission = await _service.submit(
        classId: _classId,
        lessonId: _lessonId,
        work: work,
        onProgress: (p) {
          if (!emit.isDone) emit(state.copyWith(progress: p));
        },
      );
      if (emit.isDone) return;
      emit(state.copyWith(uploading: false, submission: submission));
    } on SubmissionFailure catch (e) {
      if (emit.isDone) return;
      emit(state.copyWith(uploading: false, uploadError: e.message));
    }
  }

  void _stopWatching() {
    _timeout?.cancel();
    _submissionSub?.cancel();
    _resultSub?.cancel();
  }

  @override
  Future<void> close() {
    _stopWatching();
    return super.close();
  }
}