import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
// Check this path: it must point to your ServerConfig.
import 'package:game_edu/core/config/server_config.dart';
import 'package:game_edu/student_module/auth/data/college_model.dart';
import 'package:game_edu/student_module/faculty/service/faculty_dependencies.dart';
import '../model/faculty_model.dart';

class FacultyException implements Exception {
  const FacultyException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FacultyService {
  FacultyService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FacultyAccountProvisioner? provisioner,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _provisioner = provisioner ?? FacultyAccountProvisioner();

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FacultyAccountProvisioner _provisioner;

  /// Faculty are stored here, with role 'faculty'.
  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(ServerConfig.usersCollection);

  Future<List<CollegeModel>> fetchColleges() async {
    try {
      final snapshot = await _firestore
          .collection(ServerConfig.collegesCollection)
          .get();
      final colleges = snapshot.docs
          .map(CollegeModel.fromDoc)
          .where((college) => college.active)
          .toList()
        ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      debugPrint('Active colleges: ${colleges.length}');
      return colleges;
    } on FirebaseException catch (e) {
      debugPrint('Fetch colleges error: ${e.code} ${e.message}');
      throw FacultyException(
        e.code == 'permission-denied'
            ? 'Permission denied to access colleges'
            : 'Could not fetch colleges. Please try again.',
      );
    }
  }

  /// The form holds only the college id. The saved profile also needs the
  /// name and code, so they are looked up from the active colleges.
  Future<CollegeModel> _activeCollege(String collegeId) async {
    final colleges = await fetchColleges();
    for (final college in colleges) {
      if (college.id == collegeId) return college;
    }
    throw const FacultyException('Select an active college.');
  }

  /// The signed-in user is the HOD. The password goes only to Firebase Auth
  /// and is never written to Firestore.
  Future<void> createFaculty(
    FacultyModel draft, {
    required String password,
  }) async {
    final hodId = _auth.currentUser?.uid;
    if (hodId == null) {
      throw const FacultyException('Please sign in again.');
    }
    final me = (await _users.doc(hodId).get()).data();
    if (me?['role']?.toString().toLowerCase() != 'hod') {
      throw const FacultyException('Only a HOD can create faculty.');
    }

    // Before the Auth account is created, so a bad college leaves nothing
    // behind.
    final college = await _activeCollege(draft.collegeId);

    final uid = await _provisioner.createOrLink(
      email: draft.email,
      password: password,
      fullName: draft.fullName,
      phone: draft.phone,
    );

    final userRef = _users.doc(uid);
    final role = (await userRef.get()).data()?['role']?.toString();

    if (role == FacultyModel.facultyRole) {
      throw const FacultyException(
        'A faculty member with this email already exists.',
      );
    }
    // Never silently turn an admin, HOD or student into faculty.
    if (role != null && role.isNotEmpty) {
      throw FacultyException('This email already belongs to a $role account.');
    }

    // The draft has no uid yet, so the profile is built for the real uid.
    final faculty = FacultyModel(
      uid: uid,
      fullName: draft.fullName,
      email: draft.email,
      phone: draft.phone,
      collegeId: draft.collegeId,
      department: draft.department,
      designation: draft.designation,
    );
    await userRef.set(
      faculty.toCreateMap(hodId: hodId, college: college),
      SetOptions(merge: true),
    );
  }

  /// Keeps the saved hodId, role, isActive, email and createdAt.
  Future<void> updateFaculty(FacultyModel faculty) async {
    final college = await _activeCollege(faculty.collegeId);
    await _users
        .doc(faculty.uid)
        .update(faculty.toUpdateMap(college: college));
  }

  Future<List<FacultyModel>> fetchFaculty({required bool isActive}) async {
    final hodId = _auth.currentUser?.uid;
    if (hodId == null) {
      throw const FacultyException('Please sign in again.');
    }
    // Only faculty mapped to the signed-in HOD. Equality filters only, so no
    // composite index is needed.
    final snapshot = await _users
        .where('role', isEqualTo: FacultyModel.facultyRole)
        .where('hodId', isEqualTo: hodId)
        .where('isActive', isEqualTo: isActive)
        .get();
    // Sorted here, not in the query.
    return snapshot.docs
        .map((doc) => FacultyModel.fromMap(doc.id, doc.data()))
        .toList()
      ..sort((a, b) =>
          a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()));
  }

  Future<void> setFacultyActive(String uid, {required bool isActive}) =>
      _users.doc(uid).update({
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      });
}