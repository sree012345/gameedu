import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:game_edu/student_module/auth/data/college_model.dart';
import 'package:game_edu/student_module/auth/data/user_model.dart';

/// A faculty profile stored in the environment's users collection.
class FacultyModel extends Equatable {
  const FacultyModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.collegeId,
    required this.department,
    required this.designation,
    this.collegeName = '',
    this.collegeCode = '',
    this.hodId = '',
    this.role = facultyRole,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  static const facultyRole = 'faculty';

  /// Firebase Auth UID and Firestore document ID.
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String role;
  final String collegeId;
  final String collegeName;
  final String collegeCode;
  final String department;
  final String hodId;
  final String designation;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory FacultyModel.fromMap(String uid, Map<String, dynamic> map) {
    final user = UserModel.fromMap(uid, map);

    return FacultyModel(
      uid: uid,
      fullName: user.fullName,
      email: user.email ?? '',
      phone: user.phone ?? '',
      collegeId: user.collegeId,
      collegeName: user.college,
      collegeCode: user.collegeCode,
      department: map['department'] as String? ?? '',
      hodId: map['hodId'] as String? ?? '',
      designation: map['designation'] as String? ?? '',
      role: map['role'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? false,
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    );
  }

  Map<String, dynamic> toCreateMap({
    required String hodId,
    required CollegeModel college,
  }) {
    final profile = UserModel(
      uid: uid,
      fullName: fullName,
      college: college.name,
      collegeId: college.id,
      collegeCode: college.code,
      studentId: '',
      email: email,
      phone: phone,
    ).toMap()
      ..remove('studentId')
      ..remove('email');

    return {
      ...profile,
      'email': email,
      'department': department,
      'designation': designation,
      'hodId': hodId,
      'role': facultyRole,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Fields the HOD can edit through the faculty form.
  Map<String, dynamic> toUpdateMap({required CollegeModel college}) => {
        'fullName': fullName,
        'phone': phone,
        'collegeId': college.id,
        'college': college.name,
        'collegeCode': college.code,
        'department': department,
        'designation': designation,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  @override
  List<Object?> get props => [
        uid,
        fullName,
        email,
        phone,
        role,
        collegeId,
        collegeName,
        collegeCode,
        department,
        hodId,
        designation,
        isActive,
        createdAt,
        updatedAt,
      ];
}