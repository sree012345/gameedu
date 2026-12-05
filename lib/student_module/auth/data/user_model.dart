import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  const UserModel({
    required this.uid,
    required this.fullName,
    required this.college,
    required this.studentId,
    this.collegeId = '',
    this.collegeCode = '',
    this.email,
    this.phone,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String fullName;

  // College details
  final String college;
  final String collegeId;
  final String collegeCode;

  final String studentId;
  final String? email;
  final String? phone;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  static String _s(Object? value) =>
      (value ?? '').toString().trim();

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }

  factory UserModel.fromMap(
    String uid,
    Map<String, dynamic> map,
  ) {
    final collegeData = map['college'];

    final collegeMap = collegeData is Map
        ? Map<String, dynamic>.from(collegeData)
        : <String, dynamic>{};

    return UserModel(
      uid: uid,
      fullName: _s(map['fullName']),

      college: collegeData is String
          ? collegeData
          : _s(collegeMap['name']),

      collegeId: _s(
        collegeMap['id'] ?? map['collegeId'],
      ),

      collegeCode: _s(
        collegeMap['code'] ?? map['collegeCode'],
      ),

      studentId: _s(map['studentId']),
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
      email: email ?? this.email,
      phone: phone ?? this.phone,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}