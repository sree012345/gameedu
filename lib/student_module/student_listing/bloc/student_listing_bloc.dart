import 'package:flutter_bloc/flutter_bloc.dart';

import '../service/student_listing_service.dart';
import 'student_listing_event.dart';
import 'student_listing_state.dart';

class StudentListingBloc extends Bloc<StudentListingEvent, StudentListingState> {
  StudentListingBloc({required StudentListingService service})
      : _service = service,
        super(const StudentListingState()) {
    on<StudentListingRequested>(_onLoad);
    on<StudentListingRefreshRequested>(_onLoad);
    on<StudentListingTabChanged>((e, emit) => emit(state.copyWith(tab: e.tab)));
    on<StudentListingSearchChanged>(
      (e, emit) => emit(state.copyWith(searchQuery: e.query)),
    );
    on<StudentListingActiveStatusChanged>(_onStatusChanged);
  }

  final StudentListingService _service;

  /// Used only by the popup, so it is not kept in the list state.
  Future<List<RegisteredClass>> fetchRegisteredClasses(String uid) =>
      _service.fetchRegisteredClasses(uid);

  Future<void> _onLoad(StudentListingEvent event, Emitter<StudentListingState> emit) async {
    emit(state.copyWith(listStatus: StudentListingStatus.loading));
    try {
      final students = await _service.fetchCollegeStudents();
      emit(state.copyWith(
        listStatus: StudentListingStatus.success,
        students: students,
      ));
    } on StudentListingFailure catch (e) {
      emit(state.copyWith(
        listStatus: StudentListingStatus.failure,
        message: e.message,
      ));
    } catch (_) {
      emit(state.copyWith(
        listStatus: StudentListingStatus.failure,
        message: 'Could not load students.',
      ));
    }
  }

  Future<void> _onStatusChanged(
    StudentListingActiveStatusChanged event,
    Emitter<StudentListingState> emit,
  ) async {
    if (state.busyUid != null) return;

    final index = state.students.indexWhere((s) => s.uid == event.uid);
    if (index == -1) return;
    final student = state.students[index];

    emit(state.copyWith(busyUid: event.uid));
    try {
      await _service.setActive(event.uid, isActive: event.isActive);

      final updated = [
        for (final s in state.students)
          if (s.uid == event.uid) s.copyWith(isActive: event.isActive) else s,
      ];
      emit(state.copyWith(
        students: updated,
        clearBusyUid: true,
        message:
            '${student.fullName} ${event.isActive ? 'activated' : 'deactivated'}.',
      ));
    } on StudentListingFailure catch (e) {
      emit(state.copyWith(clearBusyUid: true, message: e.message));
    } catch (_) {
      emit(state.copyWith(
        clearBusyUid: true,
        message: 'Could not update status. Please try again.',
      ));
    }
  }
}