import 'package:flutter_bloc/flutter_bloc.dart';

import '../service/faculty_service.dart';
import 'faculty_event.dart';
import 'faculty_state.dart';

class FacultyBloc extends Bloc<FacultyEvent, FacultyState> {
  FacultyBloc({required FacultyService service})
      : _service = service,
        super(const FacultyState()) {
    on<FacultyListRequested>((event, emit) => _loadList(emit));
    on<FacultyRefreshRequested>((event, emit) => _loadList(emit));
    on<FacultyTabChanged>(_onTabChanged);
    on<FacultySearchChanged>(
      (event, emit) => emit(state.copyWith(searchQuery: event.query)),
    );
    on<FacultyCreateFormOpened>(
      (event, emit) => _openForm(emit, const FacultyFormValues(), null),
    );
    on<FacultyEditFormOpened>(
      (event, emit) => _openForm(
        emit,
        FacultyFormValues.fromModel(event.faculty),
        event.faculty.uid,
      ),
    );
    on<FacultyOptionsRetried>((event, emit) => _loadColleges(emit));
    on<FacultyFieldChanged>(_onFieldChanged);
    on<FacultyFormSubmitted>(_onSubmitted);
    on<FacultyActiveStatusChanged>(_onActiveChanged);
  }

  final FacultyService _service;

  // Used to ignore responses that arrive after a newer request.
  int _listRequest = 0;
  int _optionsRequest = 0;

  Future<void> _onTabChanged(
    FacultyTabChanged event,
    Emitter<FacultyState> emit,
  ) async {
    if (event.tab == state.tab) return;
    emit(state.copyWith(tab: event.tab, faculty: const []));
    await _loadList(emit);
  }

  Future<void> _loadList(Emitter<FacultyState> emit) async {
    final request = ++_listRequest;
    final isActive = state.tab == FacultyTab.active;
    emit(state.copyWith(listStatus: FacultyListStatus.loading));
    try {
      final faculty = await _service.fetchFaculty(isActive: isActive);
      if (request != _listRequest || emit.isDone) return;
      emit(state.copyWith(
        faculty: faculty,
        listStatus: FacultyListStatus.success,
      ));
    } catch (error, stack) {
      addError(error, stack);
      if (request != _listRequest || emit.isDone) return;
      emit(state.copyWith(listStatus: FacultyListStatus.failure));
    }
  }

  Future<void> _openForm(
    Emitter<FacultyState> emit,
    FacultyFormValues form,
    String? uid,
  ) async {
    if (state.isSaving) return;
    emit(state.copyWith(
      form: form,
      editingUid: () => uid,
      formStatus: FacultyFormStatus.editing,
      formSession: state.formSession + 1,
      fieldErrors: const {},
      formError: () => null,
    ));
    await _loadColleges(emit);
  }

  /// Loads colleges and clears a selection that is no longer active.
  Future<void> _loadColleges(Emitter<FacultyState> emit) async {
    final request = ++_optionsRequest;
    bool stale() => request != _optionsRequest || emit.isDone;

    emit(state.copyWith(optionsLoading: true, optionsFailed: false));
    try {
      final colleges = await _service.fetchColleges();
      if (stale()) return;
      final saved = state.form[FacultyField.collegeId];
      final lost =
          saved.isNotEmpty && !colleges.any((college) => college.id == saved);
      emit(state.copyWith(
        colleges: colleges,
        form: lost ? state.form.set(FacultyField.collegeId, '') : null,
        fieldErrors: lost
            ? {
                ...state.fieldErrors,
                FacultyField.collegeId:
                    'The saved college is not active. Select another.',
              }
            : null,
        optionsLoading: false,
      ));
    } catch (error, stack) {
      addError(error, stack);
      if (stale()) return;
      emit(state.copyWith(optionsLoading: false, optionsFailed: true));
    }
  }

  void _onFieldChanged(
    FacultyFieldChanged event,
    Emitter<FacultyState> emit,
  ) {
    final field = event.field;
    if (state.formStatus != FacultyFormStatus.editing) return;
    if (field == FacultyField.email && state.isEditing) return;
    if (state.form[field] == event.value) return;

    emit(state.copyWith(
      form: state.form.set(field, event.value),
      fieldErrors: {...state.fieldErrors}..remove(field),
      formError: () => null,
    ));
  }

  Future<void> _onSubmitted(
    FacultyFormSubmitted event,
    Emitter<FacultyState> emit,
  ) async {
    // Checked and set before the first await, so a double tap saves once.
    if (state.formStatus != FacultyFormStatus.editing) return;
    if (state.optionsLoading) return;
    if (state.optionsFailed) {
      emit(state.copyWith(
        formError: () => 'Reload the colleges first.',
      ));
      return;
    }
        final errors = _validate(state.form, isEditing: state.isEditing);
    if (errors.isNotEmpty) {
      // Show only the first error. FacultyField is in the form's order.
      final first = FacultyField.values.firstWhere(errors.containsKey);
      emit(state.copyWith(fieldErrors: {first: errors[first]!}));
      return;
    }
    final uid = state.editingUid;
    final faculty = state.form.toModel(uid ?? '');
    final password = state.form[FacultyField.password];
    emit(state.copyWith(
      formStatus: FacultyFormStatus.saving,
      fieldErrors: const {},
      formError: () => null,
    ));
    try {
      if (uid == null) {
        await _service.createFaculty(faculty, password: password);
      } else {
        await _service.updateFaculty(faculty);
      }
    } catch (error, stack) {
      addError(error, stack);
      emit(state.copyWith(
        formStatus: FacultyFormStatus.editing,
        formError: () => error is FacultyException
            ? error.message
            : 'Could not save. Please try again.',
      ));
      return;
    }
    emit(state
        .copyWith(
          formStatus: FacultyFormStatus.saved,
          form: state.form.set(FacultyField.password, ''),
        )
        .withMessage(uid == null ? 'Faculty created.' : 'Faculty updated.'));
    await _loadList(emit);
  }

  Future<void> _onActiveChanged(
    FacultyActiveStatusChanged event,
    Emitter<FacultyState> emit,
  ) async {
    if (state.busyUid != null) return;
    emit(state.copyWith(busyUid: () => event.uid));
    try {
      await _service.setFacultyActive(event.uid, isActive: event.isActive);
    } catch (error, stack) {
      addError(error, stack);
      emit(state
          .copyWith(busyUid: () => null)
          .withMessage('Could not change the status. Please try again.'));
      return;
    }
    emit(state.copyWith(busyUid: () => null).withMessage(
          event.isActive ? 'Faculty activated.' : 'Faculty deactivated.',
        ));
    await _loadList(emit);
  }

  Map<FacultyField, String> _validate(
    FacultyFormValues form, {
    required bool isEditing,
  }) {
    const messages = {
      FacultyField.fullName: 'Enter the full name.',
      FacultyField.email: 'Enter the email address.',
      FacultyField.phone: 'Enter the phone number.',
      FacultyField.collegeId: 'Select a college.',
      FacultyField.department: 'Enter the department.',
      FacultyField.designation: 'Enter the designation.',
    };
    final errors = <FacultyField, String>{
      for (final entry in messages.entries)
        if (form[entry.key].trim().isEmpty) entry.key: entry.value,
    };
    // Only a new account needs a password. It is not trimmed.
    if (!isEditing && form[FacultyField.password].length < 6) {
      errors[FacultyField.password] = 'Enter at least 6 characters.';
    }

    final email = form[FacultyField.email].trim();
    // An existing email is read-only, so it is not re-validated on edit.
    if (!isEditing &&
        email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      errors[FacultyField.email] = 'Enter a valid email address.';
    }

    final phone = form[FacultyField.phone].trim();
    final digits = phone.replaceAll(RegExp(r'\D'), '').length;
    if (phone.isNotEmpty &&
        (!RegExp(r'^\+?[0-9\s\-]+$').hasMatch(phone) ||
            digits < 10 ||
            digits > 15)) {
      errors[FacultyField.phone] = 'Enter a valid phone number.';
    }
    return errors;
  }
} 