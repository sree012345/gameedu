part of 'auth_bloc.dart';

enum AuthFlow { login, register }

enum AuthMethod { email, phone }

enum AuthStatus {
  idle,
  submitting,
  otpSent,
  verifying,
  authenticated,
}

enum CollegesStatus {
  idle,
  loading,
  loaded,
  failure,
}

enum AuthField {
  loginIdentifier,
  loginPassword,
  fullName,
  registerIdentifier,
  registerPassword,
  registerConfirmPassword,
  college,
  studentId,
  terms,
  otp,
}

final class AuthFieldError {
  const AuthFieldError(this.field, this.message);

  final AuthField field;
  final String message;
}

final class AuthState extends Equatable {
  const AuthState({
    this.flow = AuthFlow.login,
    this.method = AuthMethod.email,
    this.status = AuthStatus.idle,

    // Login
    this.loginIdentifier = '',
    this.loginPassword = '',

    // Register
    this.fullName = '',
    this.registerIdentifier = '',
    this.registerPassword = '',
    this.registerConfirmPassword = '',

    // College details
    this.college = '',
    this.collegeId = '',
    this.collegeCode = '',

    this.studentId = '',
    this.termsAccepted = false,

    // College dropdown
    this.colleges = const [],
    this.collegesStatus = CollegesStatus.idle,
    this.collegesError,

    // OTP
    this.otp = '',
    this.otpTarget = '',
    this.verificationId = '',
    this.resendToken,
    this.resendSeconds = 0,

    // Errors
    this.errorField,
    this.errorMessage,
    this.serverError,
    this.message,
  });

  final AuthFlow flow;
  final AuthMethod method;
  final AuthStatus status;

  // Login
  final String loginIdentifier;
  final String loginPassword;

  // Register
  final String fullName;
  final String registerIdentifier;
  final String registerPassword;
  final String registerConfirmPassword;

  // College details
  final String college;
  final String collegeId;
  final String collegeCode;

  final String studentId;
  final bool termsAccepted;

  // College dropdown
  final List<CollegeModel> colleges;
  final CollegesStatus collegesStatus;
  final String? collegesError;

  // OTP
  final String otp;
  final String otpTarget;
  final String verificationId;
  final int? resendToken;
  final int resendSeconds;

  // Errors
  final AuthField? errorField;
  final String? errorMessage;
  final String? serverError;
  final String? message;

  // Loading flags

  bool get isLoginLoading =>
      status == AuthStatus.submitting &&
      flow == AuthFlow.login;

  bool get isRegisterLoading =>
      status == AuthStatus.submitting &&
      flow == AuthFlow.register;

  bool get isVerifying =>
      status == AuthStatus.verifying;

  bool get isBusy =>
      status == AuthStatus.submitting ||
      status == AuthStatus.verifying;

  // Identifier type

  IdentifierType get loginType =>
      AuthValidators.identifierType(loginIdentifier);

  IdentifierType get registerType =>
      AuthValidators.identifierType(registerIdentifier);

  bool get loginNeedsPassword =>
      loginType == IdentifierType.email;

  bool get registerNeedsPassword =>
      registerType == IdentifierType.email;

  // Selected college validation

  bool get hasSelectedCollege =>
      college.trim().isNotEmpty &&
      collegeId.trim().isNotEmpty &&
      collegeCode.trim().isNotEmpty;

  // Field errors

  String? _errorFor(AuthField field) =>
      errorField == field ? errorMessage : null;

  String? get loginIdentifierError =>
      _errorFor(AuthField.loginIdentifier);

  String? get loginPasswordError =>
      _errorFor(AuthField.loginPassword);

  String? get fullNameError =>
      _errorFor(AuthField.fullName);

  String? get registerIdentifierError =>
      _errorFor(AuthField.registerIdentifier);

  String? get registerPasswordError =>
      _errorFor(AuthField.registerPassword);

  String? get registerConfirmPasswordError =>
      _errorFor(AuthField.registerConfirmPassword);

  String? get collegeError =>
      _errorFor(AuthField.college);

  String? get studentIdError =>
      _errorFor(AuthField.studentId);

  String? get termsError =>
      _errorFor(AuthField.terms);

  String? get otpError =>
      _errorFor(AuthField.otp);

  String? get loginServerError =>
      flow == AuthFlow.login ? serverError : null;

  String? get registerServerError =>
      flow == AuthFlow.register ? serverError : null;

  AuthState copyWith({
    AuthFlow? flow,
    AuthMethod? method,
    AuthStatus? status,

    String? loginIdentifier,
    String? loginPassword,

    String? fullName,
    String? registerIdentifier,
    String? registerPassword,
    String? registerConfirmPassword,

    String? college,
    String? collegeId,
    String? collegeCode,

    String? studentId,
    bool? termsAccepted,

    List<CollegeModel>? colleges,
    CollegesStatus? collegesStatus,
    String? collegesError,

    String? otp,
    String? otpTarget,
    String? verificationId,
    int? resendToken,
    int? resendSeconds,

    AuthField? errorField,
    String? errorMessage,
    String? serverError,
    String? message,

    bool clearFieldError = false,
    bool clearServerError = false,
    bool clearCollegesError = false,
    bool clearMessage = false,
  }) {
    return AuthState(
      flow: flow ?? this.flow,
      method: method ?? this.method,
      status: status ?? this.status,

      loginIdentifier:
          loginIdentifier ?? this.loginIdentifier,

      loginPassword:
          loginPassword ?? this.loginPassword,

      fullName:
          fullName ?? this.fullName,

      registerIdentifier:
          registerIdentifier ?? this.registerIdentifier,

      registerPassword:
          registerPassword ?? this.registerPassword,

      registerConfirmPassword:
          registerConfirmPassword ??
          this.registerConfirmPassword,

      college: college ?? this.college,
      collegeId: collegeId ?? this.collegeId,
      collegeCode: collegeCode ?? this.collegeCode,

      studentId: studentId ?? this.studentId,

      termsAccepted:
          termsAccepted ?? this.termsAccepted,

      colleges: colleges ?? this.colleges,

      collegesStatus:
          collegesStatus ?? this.collegesStatus,

      collegesError: clearCollegesError
          ? null
          : collegesError ?? this.collegesError,

      otp: otp ?? this.otp,
      otpTarget: otpTarget ?? this.otpTarget,

      verificationId:
          verificationId ?? this.verificationId,

      resendToken:
          resendToken ?? this.resendToken,

      resendSeconds:
          resendSeconds ?? this.resendSeconds,

      errorField: clearFieldError
          ? null
          : errorField ?? this.errorField,

      errorMessage: clearFieldError
          ? null
          : errorMessage ?? this.errorMessage,

      serverError: clearServerError
          ? null
          : serverError ?? this.serverError,

      message: clearMessage
          ? null
          : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => [
    flow,
    method,
    status,
    loginIdentifier,
    loginPassword,
    fullName,
    registerIdentifier,
    registerPassword,
    registerConfirmPassword,
    college,
    collegeId,
    collegeCode,
    studentId,
    termsAccepted,
    colleges,
    collegesStatus,
    collegesError,
    otp,
    otpTarget,
    verificationId,
    resendToken,
    resendSeconds,
    errorField,
    errorMessage,
    serverError,
    message,
  ];
}