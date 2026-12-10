import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;

enum Gender {
  male('male', 'Male'),
  female('female', 'Female'),
  other('other', 'Other'),
  preferNotToSay('prefer_not_to_say', 'Prefer not to say');

  const Gender(this.value, this.label);

  final String value;
  final String label;

  static Gender? fromValue(String? value) {
    for (final g in Gender.values) {
      if (g.value == value) return g;
    }

    return null;
  }
}

enum SkillLevel {
  beginner('beginner', 'Beginner'),
  intermediate('intermediate', 'Intermediate'),
  advanced('advanced', 'Advanced');

  const SkillLevel(this.value, this.label);

  final String value;
  final String label;

  static SkillLevel fromValue(String? value) {
    for (final s in SkillLevel.values) {
      if (s.value == value) return s;
    }

    return SkillLevel.beginner;
  }
}

class PickedPhoto {
  const PickedPhoto({
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;
  final String fileName;
}

class UserProfile extends Equatable {
  const UserProfile({
    this.uid = '',
    this.fullName = '',
    this.email = '',
    this.phone = '',
    this.photoUrl = '',
    this.gender,
    this.role = studentRole,

    // College details
    this.college = '',
    this.collegeId = '',
    this.collegeCode = '',

    this.department = '',
    this.designation = '',
    this.yearOfStudy,
    this.studentId = '',
    this.interests = const [],
    this.skillLevel = SkillLevel.beginner,
    this.onboardingCompleted = false,
  });

  static const studentRole = 'student';
  static const facultyRole = 'faculty';
  static const hodRole = 'hod';
  static const adminRole = 'admin';

  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String photoUrl;
  final Gender? gender;

  /// 'student' | 'faculty' | 'hod' | 'admin'
  final String role;

  // College details
  final String college;
  final String collegeId;
  final String collegeCode;

  final String department;

  /// Faculty / HOD only (e.g. "Assistant Professor").
  final String designation;
  final int? yearOfStudy;
  final String studentId;
  final List<String> interests;
  final SkillLevel skillLevel;
  final bool onboardingCompleted;

  bool get isStudent => role == studentRole;
  bool get isFaculty => role == facultyRole;
  bool get isHod => role == hodRole;
  bool get isAdmin => role == adminRole;

  /// Faculty / HOD: gender and year of study are hidden, designation is shown.
  bool get isStaff => isFaculty || isHod;

  /// Text for the role chip on My Profile.
  String get roleLabel {
    switch (role) {
      case facultyRole:
        return 'Faculty';
      case hodRole:
        return 'HOD';
      case adminRole:
        return 'Admin';
      default:
        return 'Student';
    }
  }

  static String _s(Object? v) => (v ?? '').toString().trim();

  factory UserProfile.fromSources(
    User user,
    Map<String, dynamic>? data,
  ) {
    final d = data ?? const <String, dynamic>{};

    final year = d['yearOfStudy'];

    final collegeData = d['college'];

    final collegeMap = collegeData is Map
        ? Map<String, dynamic>.from(collegeData)
        : <String, dynamic>{};

    final savedRole = _s(d['role']).toLowerCase();

    return UserProfile(
      uid: user.uid,

      fullName: _s(d['fullName']).isNotEmpty
          ? _s(d['fullName'])
          : _s(user.displayName),

      email: _s(d['email']).isNotEmpty ? _s(d['email']) : _s(user.email),

      phone: _s(d['phone']).isNotEmpty ? _s(d['phone']) : _s(user.phoneNumber),

      photoUrl: _s(d['photoUrl']),

      gender: Gender.fromValue(d['gender'] as String?),

      // Old profiles without a role are students.
      role: savedRole.isEmpty ? studentRole : savedRole,

      // Supports old and new college structures.
      college: collegeData is String ? _s(collegeData) : _s(collegeMap['name']),

      collegeId: _s(collegeMap['id'] ?? d['collegeId']),

      collegeCode: _s(collegeMap['code'] ?? d['collegeCode']),

      department: _s(d['department']),

      designation: _s(d['designation']),

      yearOfStudy: year is num ? year.toInt() : null,

      studentId: _s(d['studentId']),

      interests:
          (d['interests'] as List?)?.map((e) => e.toString()).toList() ??
          const [],

      skillLevel: SkillLevel.fromValue(d['skillLevel'] as String?),

      onboardingCompleted: d['onboardingCompleted'] == true,
    );
  }

  @override
  List<Object?> get props => [
    uid,
    fullName,
    email,
    phone,
    photoUrl,
    gender,
    role,
    college,
    collegeId,
    collegeCode,
    department,
    designation,
    yearOfStudy,
    studentId,
    interests,
    skillLevel,
    onboardingCompleted,
  ];
}
