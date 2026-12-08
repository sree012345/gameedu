import 'package:equatable/equatable.dart';
import 'package:game_edu/student_module/auth/data/college_model.dart';
import '../model/faculty_model.dart';

enum FacultyTab { active, inactive }

enum FacultyListStatus { initial, loading, success, failure }

enum FacultyFormStatus { editing, saving, saved }

enum FacultyField {
  fullName,
  email,
  password,
  phone,
  collegeId,
  department,
  designation,
}

class FacultyFormValues extends Equatable {
  const FacultyFormValues([this.values = const {}]);

  factory FacultyFormValues.fromModel(FacultyModel m) => FacultyFormValues({
        FacultyField.fullName: m.fullName,
        FacultyField.email: m.email,
        FacultyField.phone: m.phone,
        FacultyField.collegeId: m.collegeId,
        FacultyField.department: m.department,
        FacultyField.designation: m.designation,
      });

  final Map<FacultyField, String> values;

  String operator [](FacultyField field) => values[field] ?? '';

  FacultyFormValues set(FacultyField field, String value) =>
      FacultyFormValues({...values, field: value});

  FacultyModel toModel(String uid) => FacultyModel(
        uid: uid,
        fullName: this[FacultyField.fullName].trim(),
        email: this[FacultyField.email].trim().toLowerCase(),
        phone: this[FacultyField.phone].trim(),
        collegeId: this[FacultyField.collegeId],
        department: this[FacultyField.department].trim(),
        designation: this[FacultyField.designation].trim(),
      );

  @override
  List<Object?> get props => [values];

  // Keeps the password out of bloc logs.
  @override
  bool get stringify => false;
}

class FacultyState extends Equatable {
  const FacultyState({
    this.tab = FacultyTab.active,
    this.faculty = const [],
    this.searchQuery = '',
    this.formError,
    this.listStatus = FacultyListStatus.initial,
    this.form = const FacultyFormValues(),
    this.formStatus = FacultyFormStatus.editing,
    this.formSession = 0,
    this.editingUid,
    this.fieldErrors = const {},
    this.colleges = const [],
    this.optionsLoading = false,
    this.optionsFailed = false,
    this.busyUid,
    this.message,
    this.messageId = 0,
  });

  final FacultyTab tab;
  final List<FacultyModel> faculty;
  final String searchQuery;

  /// A save failure, shown inside the popup.
  final String? formError;
  final FacultyListStatus listStatus;
  final FacultyFormValues form;
  final FacultyFormStatus formStatus;

  /// Changes each time a form opens, so text fields reload their values.
  final int formSession;
  final String? editingUid;
  final Map<FacultyField, String> fieldErrors;
  final List<CollegeModel> colleges;
  final bool optionsLoading;
  final bool optionsFailed;

  /// The faculty member whose active status is being changed.
  final String? busyUid;
  final String? message;

  /// Lets the same message be shown twice in a row.
  final int messageId;

  /// The selected tab's list, filtered by the search text.
  List<FacultyModel> get visibleFaculty {
    final query = searchQuery.trim().toLowerCase();
    if (query.isEmpty) return faculty;
    return faculty
        .where((f) => [f.fullName, f.email, f.phone, f.designation]
            .any((value) => value.toLowerCase().contains(query)))
        .toList();
  }

  bool get isEditing => editingUid != null;
  bool get isSaving => formStatus == FacultyFormStatus.saving;

  /// editingUid and busyUid take a closure so they can be reset to null.
  FacultyState copyWith({
    FacultyTab? tab,
    List<FacultyModel>? faculty,
    String? searchQuery,
    String? Function()? formError,
    FacultyListStatus? listStatus,
    FacultyFormValues? form,
    FacultyFormStatus? formStatus,
    int? formSession,
    String? Function()? editingUid,
    Map<FacultyField, String>? fieldErrors,
    List<CollegeModel>? colleges,
    bool? optionsLoading,
    bool? optionsFailed,
    String? Function()? busyUid,
    String? message,
    int? messageId,
  }) {
    return FacultyState(
      tab: tab ?? this.tab,
      faculty: faculty ?? this.faculty,
      searchQuery: searchQuery ?? this.searchQuery,
      formError: formError != null ? formError() : this.formError,
      listStatus: listStatus ?? this.listStatus,
      form: form ?? this.form,
      formStatus: formStatus ?? this.formStatus,
      formSession: formSession ?? this.formSession,
      editingUid: editingUid != null ? editingUid() : this.editingUid,
      fieldErrors: fieldErrors ?? this.fieldErrors,
      colleges: colleges ?? this.colleges,
      optionsLoading: optionsLoading ?? this.optionsLoading,
      optionsFailed: optionsFailed ?? this.optionsFailed,
      busyUid: busyUid != null ? busyUid() : this.busyUid,
      message: message ?? this.message,
      messageId: messageId ?? this.messageId,
    );
  }

  FacultyState withMessage(String text) =>
      copyWith(message: text, messageId: messageId + 1);

  @override
  List<Object?> get props => [
        tab,
        faculty,
        searchQuery,
        formError,
        listStatus,
        form,
        formStatus,
        formSession,
        editingUid,
        fieldErrors,
        colleges,
        optionsLoading,
        optionsFailed,
        busyUid,
        message,
        messageId,
      ];
}