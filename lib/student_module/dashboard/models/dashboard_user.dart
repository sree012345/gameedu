import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;

/// Signed-in user shown in the drawer and dashboard.
///
/// Supports both existing college string data
/// and the new nested college map structure.
class DashboardUser extends Equatable {
  const DashboardUser({
    required this.uid,
    this.fullName = '',
    this.email = '',
    this.phone = '',

    // College details
    this.college = '',
    this.collegeId = '',
    this.collegeCode = '',

    this.studentId = '',
    this.role = studentRole,
  });

  static const studentRole = 'student';
  static const facultyRole = 'faculty';
  static const hodRole = 'hod';
  static const adminRole = 'admin';

  final String uid;
  final String fullName;
  final String email;
  final String phone;

  // College details
  final String college;
  final String collegeId;
  final String collegeCode;

  final String studentId;

  /// 'student', 'faculty', 'hod' or 'admin'. A document with no role is a
  /// student.
  final String role;

  // ─────────────────────────────────────
  // Role helpers
  // ─────────────────────────────────────

  bool get isStudent => role == studentRole;
  bool get isFaculty => role == facultyRole;
  bool get isHod => role == hodRole;
  bool get isAdmin => role == adminRole;

  // ─────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────

  static String _clean(Object? v) =>
      (v ?? '').toString().trim();

  static String _firstNonEmpty(List<String> values) =>
      values.firstWhere(
        (v) => v.isNotEmpty,
        orElse: () => '',
      );

  // ─────────────────────────────────────
  // Firebase mapping
  // ─────────────────────────────────────

  factory DashboardUser.fromSources(
    User user,
    Map<String, dynamic>? data,
  ) {
    final d = data ?? const <String, dynamic>{};

    final collegeData = d['college'];

    final collegeMap = collegeData is Map
        ? Map<String, dynamic>.from(collegeData)
        : <String, dynamic>{};

    final savedRole = _clean(d['role']).toLowerCase();

    return DashboardUser(
      uid: user.uid,

      fullName: _firstNonEmpty([
        _clean(d['fullName']),
        _clean(user.displayName),
      ]),

      email: _firstNonEmpty([
        _clean(d['email']),
        _clean(user.email),
      ]),

      phone: _firstNonEmpty([
        _clean(d['phone']),
        _clean(user.phoneNumber),
      ]),

      // Supports both old and new college structures.
      college: collegeData is String
          ? _clean(collegeData)
          : _clean(collegeMap['name']),

      collegeId: _firstNonEmpty([
        _clean(collegeMap['id']),
        _clean(d['collegeId']),
      ]),

      collegeCode: _firstNonEmpty([
        _clean(collegeMap['code']),
        _clean(d['collegeCode']),
      ]),

      studentId: _clean(d['studentId']),

      // Old documents have no role, so they are students.
      role: savedRole.isEmpty ? studentRole : savedRole,
    );
  }

  // ─────────────────────────────────────
  // Display name
  // ─────────────────────────────────────

  String get displayName {
    if (fullName.isNotEmpty) return fullName;

    if (email.isNotEmpty) {
      return email.split('@').first;
    }

    if (phone.isNotEmpty) return phone;

    return 'Student';
  }

  String get firstName =>
      displayName.split(RegExp(r'\s+')).first;

  // ─────────────────────────────────────
  // Contact details
  // ─────────────────────────────────────

  String get contactLine =>
      email.isNotEmpty ? email : phone;

  // ─────────────────────────────────────
  // College helpers
  // ─────────────────────────────────────

  String get collegeName => college;

  bool get hasCollege => college.isNotEmpty;

  bool get hasCollegeDetails =>
      college.isNotEmpty &&
      collegeId.isNotEmpty &&
      collegeCode.isNotEmpty;

  /// RGI Institute of Technology · RGI
  String get collegeDisplayName {
    return [
      college,
      collegeCode,
    ].where((value) => value.isNotEmpty).join(' · ');
  }

  Map<String, dynamic> get collegeDetails => {
    'id': collegeId,
    'name': college,
    'code': collegeCode,
  };

  // ─────────────────────────────────────
  // User initials
  // ─────────────────────────────────────

  String get initials {
    final source = fullName.isNotEmpty
        ? fullName
        : email.isNotEmpty
            ? email.split('@').first
            : '';

    final parts = source
        .split(RegExp(r'[\s._\-]+'))
        .where((p) => p.isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'U';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return (
      parts.first[0] + parts.last[0]
    ).toUpperCase();
  }

  // ─────────────────────────────────────
  // Equatable
  // ─────────────────────────────────────

  @override
  List<Object?> get props => [
    uid,
    fullName,
    email,
    phone,
    college,
    collegeId,
    collegeCode,
    studentId,
    role,
  ];
}