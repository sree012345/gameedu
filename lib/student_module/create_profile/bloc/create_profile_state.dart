part of 'create_profile_bloc.dart';

enum CreateProfileStatus {
  loading,
  ready,
  saving,
  completed,
}

enum ProfileField {
  photo,
  fullName,
  gender,
  college,
  department,
  year,
  studentId,
  interests,
}

final class ProfileFieldError {
  const ProfileFieldError(
    this.field,
    this.message,
  );

  final ProfileField field;
  final String message;
}

final class CreateProfileState extends Equatable {
  const CreateProfileState({
    this.status = CreateProfileStatus.loading,
    this.step = 0,

    // Step 1
    this.photo,
    this.photoUrl = '',
    this.fullName = '',
    this.gender,

    // Step 2
    this.college = '',
    this.collegeId = '',
    this.collegeCode = '',
    this.colleges = const [],
    this.isCollegesLoading = false,
    this.collegesError,

    this.department = '',
    this.yearOfStudy,
    this.studentId = '',

    // Step 3
    this.interests = const [],
    this.skillLevel = SkillLevel.beginner,

    // Errors
    this.errorField,
    this.errorMessage,
    this.serverError,
  });

  static const List<String> stepTitles = [
    'Basic Details',
    'College Details',
    'Interests',
  ];

  final CreateProfileStatus status;
  final int step;

  // Basic details
  final PickedPhoto? photo;
  final String photoUrl;
  final String fullName;
  final Gender? gender;

  // College details
  final String college;
  final String collegeId;
  final String collegeCode;

  // College dropdown
  final List<CollegeModel> colleges;
  final bool isCollegesLoading;
  final String? collegesError;

  final String department;
  final int? yearOfStudy;
  final String studentId;

  // Interests
  final List<String> interests;
  final SkillLevel skillLevel;

  // Errors
  final ProfileField? errorField;
  final String? errorMessage;
  final String? serverError;

  bool get isSaving =>
      status == CreateProfileStatus.saving;

  bool get isLoading =>
      status == CreateProfileStatus.loading;

  bool get isLastStep =>
      step == ProfileConstants.stepCount - 1;

  bool get hasSelectedCollege =>
      college.trim().isNotEmpty &&
      collegeId.trim().isNotEmpty &&
      collegeCode.trim().isNotEmpty &&
      colleges.any(
        (item) =>
            item.id == collegeId &&
            item.active &&
            item.code == collegeCode,
      );

  // Find selected college from the list.
  CollegeModel? get selectedCollege {
    for (final item in colleges) {
      if (item.id == collegeId) {
        return item;
      }
    }

    return null;
  }

  // Error getters

  String? _errorFor(ProfileField field) =>
      errorField == field
          ? errorMessage
          : null;

  String? get photoError =>
      _errorFor(ProfileField.photo);

  String? get fullNameError =>
      _errorFor(ProfileField.fullName);

  String? get genderError =>
      _errorFor(ProfileField.gender);

  String? get collegeError =>
      _errorFor(ProfileField.college);

  String? get departmentError =>
      _errorFor(ProfileField.department);

  String? get yearError =>
      _errorFor(ProfileField.year);

  String? get studentIdError =>
      _errorFor(ProfileField.studentId);

  String? get interestsError =>
      _errorFor(ProfileField.interests);

  CreateProfileState copyWith({
    CreateProfileStatus? status,
    int? step,

    PickedPhoto? photo,
    String? photoUrl,
    String? fullName,
    Gender? gender,

    String? college,
    String? collegeId,
    String? collegeCode,

    List<CollegeModel>? colleges,
    bool? isCollegesLoading,
    String? collegesError,

    String? department,
    int? yearOfStudy,
    String? studentId,

    List<String>? interests,
    SkillLevel? skillLevel,

    ProfileField? errorField,
    String? errorMessage,
    String? serverError,

    bool clearPhoto = false,
    bool clearFieldError = false,
    bool clearServerError = false,
    bool clearCollegesError = false,
  }) {
    return CreateProfileState(
      status: status ?? this.status,
      step: step ?? this.step,

      photo: clearPhoto
          ? null
          : photo ?? this.photo,

      photoUrl: photoUrl ?? this.photoUrl,
      fullName: fullName ?? this.fullName,
      gender: gender ?? this.gender,

      // College details
      college: college ?? this.college,
      collegeId: collegeId ?? this.collegeId,
      collegeCode: collegeCode ?? this.collegeCode,

      colleges: colleges ?? this.colleges,

      isCollegesLoading:
          isCollegesLoading ?? this.isCollegesLoading,

      collegesError: clearCollegesError
          ? null
          : collegesError ?? this.collegesError,

      department: department ?? this.department,

      yearOfStudy:
          yearOfStudy ?? this.yearOfStudy,

      studentId: studentId ?? this.studentId,

      interests: interests ?? this.interests,

      skillLevel:
          skillLevel ?? this.skillLevel,

      errorField: clearFieldError
          ? null
          : errorField ?? this.errorField,

      errorMessage: clearFieldError
          ? null
          : errorMessage ?? this.errorMessage,

      serverError: clearServerError
          ? null
          : serverError ?? this.serverError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    step,
    photo,
    photoUrl,
    fullName,
    gender,
    college,
    collegeId,
    collegeCode,
    colleges,
    isCollegesLoading,
    collegesError,
    department,
    yearOfStudy,
    studentId,
    interests,
    skillLevel,
    errorField,
    errorMessage,
    serverError,
  ];
}