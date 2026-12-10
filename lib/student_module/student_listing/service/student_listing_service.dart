import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:game_edu/core/config/server_config.dart';
import 'package:game_edu/student_module/auth/data/user_model.dart';

/// Friendly error thrown by [StudentListingService].
class StudentListingFailure implements Exception {
  const StudentListingFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// One class a student has registered for.
class RegisteredClass {
  const RegisteredClass({required this.title, this.startsAt, this.endsAt});

  factory RegisteredClass.fromMap(Map<String, dynamic> data) {
    DateTime? date(Object? v) => v is Timestamp ? v.toDate() : null;
    final title = (data['classTitle'] ?? '').toString().trim();

    return RegisteredClass(
      title: title.isEmpty ? 'Untitled class' : title,
      startsAt: date(data['startsAt']),
      endsAt: date(data['endsAt']),
    );
  }

  final String title;
  final DateTime? startsAt;
  final DateTime? endsAt;
}

/// Loads the students of the signed-in user's college and updates their
/// active / inactive status.
class StudentListingService {
  StudentListingService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  String? _cachedUid;
  String? _collegeId;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(ServerConfig.usersCollection);

  // ─────────────────────────────────────
  // College id of the signed-in user
  // ─────────────────────────────────────

  Future<String> _currentCollegeId() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw const StudentListingFailure('Please sign in again', code: 'unauthenticated');
    }

    // Cache per user so a different account never sees the old college.
    final cached = _collegeId;
    if (cached != null && _cachedUid == uid) return cached;

    final snap = await _users.doc(uid).get();
    final me = UserModel.fromMap(uid, snap.data() ?? <String, dynamic>{});

    if (me.collegeId.isEmpty) {
      throw const StudentListingFailure(
        'No college is linked to your account',
        code: 'no-college',
      );
    }
    _cachedUid = uid;
    return _collegeId = me.collegeId;
  }

  // ─────────────────────────────────────
  // Fetch students of that college
  // ─────────────────────────────────────

  Future<List<UserModel>> fetchCollegeStudents() async {
    try {
      final collegeId = await _currentCollegeId();
      debugPrint('Students: loading for college $collegeId');

      // Two queries: some old profiles keep `collegeId` at the top level
      // instead of `college.id`. Results are merged by uid.
      final results = await Future.wait([
        _users.where('college.id', isEqualTo: collegeId).get(),
        _users.where('collegeId', isEqualTo: collegeId).get(),
      ]);

      final byUid = <String, UserModel>{};
      for (final snap in results) {
        for (final doc in snap.docs) {
          byUid[doc.id] = UserModel.fromMap(doc.id, doc.data());
        }
      }

      // Role is filtered here so profiles with a missing role still appear.
      final students = byUid.values.where((u) => u.isStudent).toList()
        ..sort(
          (a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()),
        );

      debugPrint('Students: ${students.length} found');
      return students;
    } on StudentListingFailure {
      rethrow;
    } on FirebaseException catch (e) {
      debugPrint('Students error ${e.code}: ${e.message}');
      throw StudentListingFailure(
        e.code == 'permission-denied'
            ? 'Permission denied to view students'
            : 'Could not load students. Please try again.',
        code: e.code,
      );
    } catch (e) {
      debugPrint('Students error: $e');
      throw const StudentListingFailure('Something went wrong while loading students.');
    }
  }

  // ─────────────────────────────────────
  // Classes one student registered for
  // ─────────────────────────────────────

  Future<List<RegisteredClass>> fetchRegisteredClasses(String uid) async {
    try {
      final snapshot = await _firestore
          .collection(ServerConfig.classRegistrationsCollection)
          .where('uid', isEqualTo: uid)
          .get();

      // Sorted here, so no composite index is needed. Newest first.
      final oldest = DateTime(0);
      return snapshot.docs
          .map((doc) => RegisteredClass.fromMap(doc.data()))
          .toList()
        ..sort((a, b) => (b.startsAt ?? oldest).compareTo(a.startsAt ?? oldest));
    } on FirebaseException catch (e) {
      debugPrint('Registered classes error ${e.code}: ${e.message}');
      throw StudentListingFailure(
        e.code == 'permission-denied'
            ? 'Permission denied to view classes'
            : 'Could not load classes. Please try again.',
        code: e.code,
      );
    }
  }

  // ─────────────────────────────────────
  // Activate / deactivate
  // ─────────────────────────────────────

  Future<void> setActive(String uid, {required bool isActive}) async {
    try {
      await _users.doc(uid).update({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (e) {
      debugPrint('Student status error ${e.code}: ${e.message}');
      throw StudentListingFailure(
        e.code == 'permission-denied'
            ? 'Permission denied to change status'
            : 'Could not update status. Please try again.',
        code: e.code,
      );
    }
  }
}