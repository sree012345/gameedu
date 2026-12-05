import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:game_edu/student_module/auth/data/college_model.dart';

import '../constants/profile_constants.dart';
import '../models/user_profile.dart';
import '../services/create_profile_service.dart';
import '../validators/profile_validators.dart';

part 'create_profile_event.dart';
part 'create_profile_state.dart';

class CreateProfileBloc
    extends Bloc<CreateProfileEvent, CreateProfileState> {
  CreateProfileBloc({
    required CreateProfileService service,
  }) : _service = service,
       super(const CreateProfileState()) {

    on<CreateProfileStarted>(_onStarted);

    on<ProfileCollegesRequested>(
      _onCollegesRequested,
    );

    // Step 1

    on<ProfilePhotoSelected>(_onPhotoSelected);

    on<ProfilePhotoRemoved>(
      (e, emit) => emit(
        _typing(ProfileField.photo).copyWith(
          clearPhoto: true,
          photoUrl: '',
        ),
      ),
    );

    on<ProfileFullNameChanged>(
      (e, emit) => emit(
        _typing(ProfileField.fullName).copyWith(
          fullName: e.value,
        ),
      ),
    );

    on<ProfileGenderSelected>(
      (e, emit) => emit(
        _typing(ProfileField.gender).copyWith(
          gender: e.gender,
        ),
      ),
    );

    // Step 2

    on<ProfileCollegeChanged>(_onCollegeChanged);

    on<ProfileDepartmentChanged>(
      (e, emit) => emit(
        _typing(ProfileField.department).copyWith(
          department: e.value,
        ),
      ),
    );

    on<ProfileYearSelected>(
      (e, emit) => emit(
        _typing(ProfileField.year).copyWith(
          yearOfStudy: e.year,
        ),
      ),
    );

    on<ProfileStudentIdChanged>(
      (e, emit) => emit(
        _typing(ProfileField.studentId).copyWith(
          studentId: e.value,
        ),
      ),
    );

    // Step 3

    on<ProfileInterestToggled>(
      _onInterestToggled,
    );

    on<ProfileSkillLevelSelected>(
      (e, emit) => emit(
        state.copyWith(
          skillLevel: e.level,
          clearServerError: true,
        ),
      ),
    );

    // Navigation

    on<ProfileNextPressed>(_onNext);

    on<ProfileBackPressed>(_onBack);

    on<ProfileSkipPressed>(_onSkip);
  }

  final CreateProfileService _service;

  bool _initializing = false;
  bool _loadingColleges = false;

  // ─────────────────────────────────────
  // Load existing user profile
  // ─────────────────────────────────────

  Future<void> _onStarted(
    CreateProfileStarted event,
    Emitter<CreateProfileState> emit,
  ) async {
    if (_initializing || state.isSaving) return;

    _initializing = true;

    emit(
      state.copyWith(
        status: CreateProfileStatus.loading,
        clearServerError: true,
      ),
    );

    try {
      final profile = await _service.getProfile();

      if (emit.isDone) return;

      emit(
        state.copyWith(
          status: CreateProfileStatus.ready,

          fullName: profile.fullName,
          photoUrl: profile.photoUrl,
          gender: profile.gender,

          // Existing registered college
          college: profile.college,
          collegeId: profile.collegeId,
          collegeCode: profile.collegeCode,

          department: profile.department,
          yearOfStudy: profile.yearOfStudy,
          studentId: profile.studentId,

          interests: profile.interests,
          skillLevel: profile.skillLevel,
        ),
      );

      // Fetch colleges and auto-select the matching college.
      await _loadColleges(emit);

    } on ProfileFailure catch (e) {
      if (emit.isDone) return;

      emit(
        state.copyWith(
          status: CreateProfileStatus.ready,
          serverError: e.message,
        ),
      );
    } finally {
      _initializing = false;
    }
  }

  // ─────────────────────────────────────
  // Fetch colleges / Retry
  // ─────────────────────────────────────

  Future<void> _onCollegesRequested(
    ProfileCollegesRequested event,
    Emitter<CreateProfileState> emit,
  ) async {
    if (_initializing || state.isSaving) return;

    await _loadColleges(emit);
  }

  Future<void> _loadColleges(
    Emitter<CreateProfileState> emit,
  ) async {
    if (_loadingColleges) return;

    _loadingColleges = true;

    emit(
      state.copyWith(
        isCollegesLoading: true,
        clearCollegesError: true,
      ),
    );

    try {
      final colleges = await _service.fetchColleges();

      if (emit.isDone) return;

      final matchedCollege = _findMatchingCollege(
        colleges: colleges,
        collegeId: state.collegeId,
        collegeCode: state.collegeCode,
        collegeName: state.college,
      );

      emit(
        state.copyWith(
          colleges: colleges,

          isCollegesLoading: false,
          clearCollegesError: true,

          // Automatically fill matching college details.
          college:
              matchedCollege?.name ?? state.college,

          collegeId:
              matchedCollege?.id ?? '',

          collegeCode:
              matchedCollege?.code ?? state.collegeCode,
        ),
      );
    } on ProfileFailure catch (e) {
      if (emit.isDone) return;

      emit(
        state.copyWith(
          isCollegesLoading: false,
          collegesError: e.message,
        ),
      );
    } finally {
      _loadingColleges = false;
    }
  }

  // ─────────────────────────────────────
  // Find the registered college
  // ─────────────────────────────────────

  String _normalize(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  CollegeModel? _findMatchingCollege({
    required List<CollegeModel> colleges,
    required String collegeId,
    required String collegeCode,
    required String collegeName,
  }) {
    // Priority 1: Match Firestore document ID.
    if (collegeId.trim().isNotEmpty) {
      for (final item in colleges) {
        if (item.id == collegeId.trim()) {
          return item;
        }
      }

      // A saved ID exists but is not in the active list.
      // Do not silently select a different college.
      return null;
    }

    // Priority 2: Match college code.
    if (collegeCode.trim().isNotEmpty) {
      final code = _normalize(collegeCode);

      final matches = colleges.where(
        (item) => _normalize(item.code) == code,
      ).toList();

      if (matches.length == 1) {
        return matches.first;
      }

      if (matches.length > 1) {
        final name = _normalize(collegeName);

        final nameMatches = matches.where(
          (item) => _normalize(item.name) == name,
        ).toList();

        if (nameMatches.length == 1) {
          return nameMatches.first;
        }

        return null;
      }
    }

    // Priority 3: Match existing college name.
    if (collegeName.trim().isNotEmpty) {
      final name = _normalize(collegeName);

      final matches = colleges.where(
        (item) => _normalize(item.name) == name,
      ).toList();

      if (matches.length == 1) {
        return matches.first;
      }
    }

    return null;
  }

  // ─────────────────────────────────────
  // College dropdown selection
  // ─────────────────────────────────────

  void _onCollegeChanged(
    ProfileCollegeChanged event,
    Emitter<CreateProfileState> emit,
  ) {
    if (state.isSaving || state.isCollegesLoading) {
      return;
    }

    CollegeModel? selected;

    for (final item in state.colleges) {
      if (item.id == event.college.id && item.active) {
        selected = item;
        break;
      }
    }

    if (selected == null) return;

    emit(
      _typing(ProfileField.college).copyWith(
        college: selected.name,
        collegeId: selected.id,
        collegeCode: selected.code,
      ),
    );
  }

  // ─────────────────────────────────────
  // Photo selection
  // ─────────────────────────────────────

  void _onPhotoSelected(
    ProfilePhotoSelected event,
    Emitter<CreateProfileState> emit,
  ) {
    final message = ProfileValidators.photo(
      event.photo,
    );

    if (message != null) {
      _showFieldError(
        emit,
        ProfileFieldError(
          ProfileField.photo,
          message,
        ),
      );

      return;
    }

    emit(
      _typing(ProfileField.photo).copyWith(
        photo: event.photo,
      ),
    );
  }

  // ─────────────────────────────────────
  // Interest selection
  // ─────────────────────────────────────

  void _onInterestToggled(
    ProfileInterestToggled event,
    Emitter<CreateProfileState> emit,
  ) {
    final list = List<String>.of(
      state.interests,
    );

    if (!list.remove(event.id)) {
      list.add(event.id);
    }

    emit(
      _typing(ProfileField.interests).copyWith(
        interests: list,
      ),
    );
  }

  // ─────────────────────────────────────
  // Next / Finish
  // ─────────────────────────────────────

  Future<void> _onNext(
    ProfileNextPressed event,
    Emitter<CreateProfileState> emit,
  ) async {
    if (state.isSaving || state.isLoading) {
      return;
    }

    if (state.step == 1 &&
        state.isCollegesLoading) {
      return;
    }

    final error = _firstError(state.step);

    if (error != null) {
      _showFieldError(emit, error);
      return;
    }

    if (!state.isLastStep) {
      emit(
        state.copyWith(
          step: state.step + 1,
          clearFieldError: true,
          clearServerError: true,
        ),
      );

      return;
    }

    await _finish(emit);
  }

  // ─────────────────────────────────────
  // Back
  // ─────────────────────────────────────

  void _onBack(
    ProfileBackPressed event,
    Emitter<CreateProfileState> emit,
  ) {
    if (state.isSaving || state.step == 0) {
      return;
    }

    emit(
      state.copyWith(
        step: state.step - 1,
        clearFieldError: true,
        clearServerError: true,
      ),
    );
  }

  // ─────────────────────────────────────
  // Skip
  // ─────────────────────────────────────

  Future<void> _onSkip(
    ProfileSkipPressed event,
    Emitter<CreateProfileState> emit,
  ) async {
    if (state.isSaving || state.isLoading) {
      return;
    }

    emit(
      state.copyWith(
        status: CreateProfileStatus.saving,
        clearFieldError: true,
        clearServerError: true,
      ),
    );

    try {
      await _service.skip();

      if (emit.isDone) return;

      emit(
        state.copyWith(
          status: CreateProfileStatus.completed,
        ),
      );
    } on ProfileFailure catch (e) {
      if (emit.isDone) return;

      emit(
        state.copyWith(
          status: CreateProfileStatus.ready,
          serverError: e.message,
        ),
      );
    }
  }

  // ─────────────────────────────────────
  // Finish and save profile
  // ─────────────────────────────────────

  Future<void> _finish(
    Emitter<CreateProfileState> emit,
  ) async {
    // Revalidate all steps before saving.
    for (var step = 0;
        step < ProfileConstants.stepCount;
        step++) {
      final error = _firstError(step);

      if (error != null) {
        emit(
          state.copyWith(
            step: step,
            errorField: error.field,
            errorMessage: error.message,
            clearServerError: true,
          ),
        );

        return;
      }
    }

    // Capture current form values before asynchronous calls.
    final form = state;

    emit(
      state.copyWith(
        status: CreateProfileStatus.saving,
        clearFieldError: true,
        clearServerError: true,
      ),
    );

    try {
      String photoUrl = form.photoUrl;

      final photo = form.photo;

      if (photo != null) {
        photoUrl = await _service.uploadPhoto(
          bytes: photo.bytes,
          fileName: photo.fileName,
        );
      }

      await _service.saveProfile(
        UserProfile(
          fullName: form.fullName.trim(),
          gender: form.gender,

          // College details
          college: form.college.trim(),
          collegeId: form.collegeId.trim(),
          collegeCode: form.collegeCode.trim(),

          department: form.department.trim(),
          yearOfStudy: form.yearOfStudy,
          studentId: form.studentId.trim(),

          interests: form.interests,
          skillLevel: form.skillLevel,
        ),

        photoUrl: photoUrl,
      );

      if (emit.isDone) return;

      emit(
        state.copyWith(
          status: CreateProfileStatus.completed,
        ),
      );
    } on ProfileFailure catch (e) {
      if (emit.isDone) return;

      emit(
        state.copyWith(
          status: CreateProfileStatus.ready,
          serverError: e.message,
        ),
      );
    }
  }

  // ─────────────────────────────────────
  // Validation
  // ─────────────────────────────────────

  ProfileFieldError? _firstError(int step) {
    switch (step) {
      case 0:
        return _first([
          (
            ProfileField.fullName,
            ProfileValidators.fullName(
              state.fullName,
            ),
          ),
          (
            ProfileField.gender,
            ProfileValidators.gender(
              state.gender,
            ),
          ),
        ]);

      case 1:
        return _first([
          (
            ProfileField.college,
            state.isCollegesLoading
                ? 'Please wait while colleges are loading'
                : !state.hasSelectedCollege
                    ? 'Please select a valid college'
                    : ProfileValidators.college(
                        state.college,
                      ),
          ),
          (
            ProfileField.department,
            ProfileValidators.department(
              state.department,
            ),
          ),
          (
            ProfileField.year,
            ProfileValidators.year(
              state.yearOfStudy,
            ),
          ),
          (
            ProfileField.studentId,
            ProfileValidators.studentId(
              state.studentId,
            ),
          ),
        ]);

      default:
        return _first([
          (
            ProfileField.interests,
            ProfileValidators.interests(
              state.interests,
            ),
          ),
        ]);
    }
  }

  ProfileFieldError? _first(
    List<(ProfileField, String?)> checks,
  ) {
    for (final (field, message) in checks) {
      if (message != null) {
        return ProfileFieldError(
          field,
          message,
        );
      }
    }

    return null;
  }

  void _showFieldError(
    Emitter<CreateProfileState> emit,
    ProfileFieldError error,
  ) {
    emit(
      state.copyWith(
        clearServerError: true,
        errorField: error.field,
        errorMessage: error.message,
      ),
    );
  }

  CreateProfileState _typing(
    ProfileField field,
  ) {
    return state.copyWith(
      clearFieldError: state.errorField == field,
      clearServerError: true,
    );
  }
}