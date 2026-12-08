import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  const UserModel({
    required this.uid,
    required this.fullName,
    required this.college,
    required this.studentId,
    this.collegeId = '',
    this.collegeCode = '',
    this.role = studentRole,
    this.isActive = true,
    this.email,
    this.phone,
    this.createdAt,
    this.updatedAt,
  });

  static const studentRole = 'student';
  static const facultyRole = 'faculty';
  static const hodRole = 'hod';
  static const adminRole = 'admin';

  final String uid;
  final String fullName;
  final String college;
  final String collegeId;
  final String collegeCode;
  final String studentId;
  final String role;
  final bool isActive;
  final String? email;
  final String? phone;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isStudent => role == studentRole;
  bool get isFaculty => role == facultyRole;
  bool get isHod => role == hodRole;
  bool get isAdmin => role == adminRole;

  static String _s(Object? value) => (value ?? '').toString().trim();

  static DateTime? _toDate(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    return null;
  }

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    final collegeData = map['college'];
    final collegeMap = collegeData is Map
        ? Map<String, dynamic>.from(collegeData)
        : <String, dynamic>{};

    final savedRole = _s(map['role']).toLowerCase();
    final role = savedRole.isEmpty ? studentRole : savedRole;
    final savedStatus = map['isActive'];

    return UserModel(
      uid: uid,
      fullName: _s(map['fullName']),
      college: collegeData is String ? collegeData : _s(collegeMap['name']),
      collegeId: _s(collegeMap['id'] ?? map['collegeId']),
      collegeCode: _s(collegeMap['code'] ?? map['collegeCode']),
      studentId: _s(map['studentId']),
      role: role,
      // Legacy profiles can omit the status. Faculty must be explicitly active.
      isActive: savedStatus == null ? role != facultyRole : savedStatus == true,
      email: map['email'] as String?,
      phone: map['phone'] as String?,
      createdAt: _toDate(map['createdAt']),
      updatedAt: _toDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'college': {
        'id': collegeId,
        'name': college,
        'code': collegeCode,
      },
      'studentId': studentId,
      'role': role,
      'email': email,
      'phone': phone,
    };
  }

  UserModel copyWith({
    String? fullName,
    String? college,
    String? collegeId,
    String? collegeCode,
    String? studentId,
    String? role,
    bool? isActive,
    String? email,
    String? phone,
  }) {
    return UserModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      college: college ?? this.college,
      collegeId: collegeId ?? this.collegeId,
      collegeCode: collegeCode ?? this.collegeCode,
      studentId: studentId ?? this.studentId,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}