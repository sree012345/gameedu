import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:game_edu/core/config/server_config.dart';

import '../models/class_item.dart';

class ClassesFailure implements Exception {
  const ClassesFailure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class ClassesService {
  ClassesService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  // ─────────────────────────────────────
  // Get student's college code
  // ─────────────────────────────────────

  Future<String> _getUserCollegeCode(String uid) async {
    try {
      final profile = await _firestore
          .collection(ServerConfig.usersCollection)
          .doc(uid)
          .get();

      final data = profile.data();

      if (data == null) return '';

      final college = data['college'];

      // New college map structure.
      if (college is Map) {
        return (college['code'] ?? '')
            .toString()
            .trim();
      }

      // Support old documents with collegeCode.
      final collegeCode =
          (data['collegeCode'] ?? '').toString().trim();

      if (collegeCode.isNotEmpty) {
        return collegeCode;
      }

      // Legacy documents may store the college code directly.
      if (college is String) {
        return college.trim();
      }

      return '';
    } on FirebaseException {
      // General classes remain available.
      return '';
    }
  }

  // ─────────────────────────────────────
  // Fetch classes
  // ─────────────────────────────────────

  Future<List<ClassItem>> fetchClasses() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw const ClassesFailure(
        'Session expired. Please login again.',
        code: 'no-user',
      );
    }

    final collegeCode = await _getUserCollegeCode(
      user.uid,
    );

    try {
      final snapshot = await _firestore
          .collection(ServerConfig.classesCollection)
          .get();

      final items = <ClassItem>[];

      for (final doc in snapshot.docs) {
        final item = ClassItem.tryFromDoc(doc);

        if (item == null) continue;

        // General classes + student's college classes.
        if (item.isVisibleTo(collegeCode)) {
          items.add(item);
        }
      }

      // Sort classes by starting date.
      items.sort(
        (a, b) => a.startsAt.compareTo(b.startsAt),
      );

      return items;
    } on FirebaseException catch (e) {
      final message = switch (e.code) {
        'permission-denied' =>
          'You do not have permission to view classes',

        'unavailable' || 'network-request-failed' =>
          'No internet connection',

        _ => 'Could not load classes',
      };

      throw ClassesFailure(
        message,
        code: e.code,
      );
    }
  }

  // ─────────────────────────────────────
  // Fetch only student's college classes
  // ─────────────────────────────────────

  Future<List<ClassItem>> fetchMyClasses() async {
    final classes = await fetchClasses();

    return classes
        .where((item) => item.isCollegeClass)
        .toList();
  }

  // ─────────────────────────────────────
  // NEW: ids of the classes this student registered for
  // ─────────────────────────────────────

  Future<Set<String>> fetchRegisteredClassIds() async {
    final user = _auth.currentUser;
    if (user == null) return <String>{};

    try {
      final snapshot = await _firestore
          .collection(ServerConfig.classRegistrationsCollection)
          .where('uid', isEqualTo: user.uid)
          .get();

      return {
        for (final doc in snapshot.docs)
          (doc.data()['classId'] ?? '').toString(),
      }..remove('');
    } on FirebaseException {
      // The list still loads. Cards just show "Register" until it works.
      return <String>{};
    }
  }

  // ─────────────────────────────────────
  // NEW: register for a class
  // One document per student per class: {classId}_{uid}
  // ─────────────────────────────────────

  Future<void> registerForClass(ClassItem item) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw const ClassesFailure(
        'Session expired. Please login again.',
        code: 'no-user',
      );
    }

    try {
      final userSnap = await _firestore
          .collection(ServerConfig.usersCollection)
          .doc(user.uid)
          .get();
      final data = userSnap.data() ?? <String, dynamic>{};

      final collegeField = data['college'];
      final collegeMap = collegeField is Map
          ? Map<String, dynamic>.from(collegeField)
          : <String, dynamic>{};

      final collegeCode = (collegeMap['code'] ?? data['collegeCode'] ??
              (collegeField is String ? collegeField : ''))
          .toString()
          .trim();
      final collegeId =
          (collegeMap['id'] ?? data['collegeId'] ?? '').toString().trim();

      // General classes + the student's own college classes only.
      if (!item.isVisibleTo(collegeCode)) {
        throw const ClassesFailure(
          'This class is not available for your college',
          code: 'wrong-college',
        );
      }

      final ref = _firestore
          .collection(ServerConfig.classRegistrationsCollection)
          .doc('${item.id}_${user.uid}');

      await _firestore.runTransaction((tx) async {
        final existing = await tx.get(ref);
        if (existing.exists) return; // already registered

        tx.set(ref, <String, dynamic>{
          'classId': item.id,
          'classTitle': item.title,
          'startsAt': Timestamp.fromDate(item.startsAt),
          'endsAt': Timestamp.fromDate(item.endsAt),
          'uid': user.uid,
          'fullName': (data['fullName'] ?? user.displayName ?? '').toString(),
          'email': data['email'] ?? user.email,
          'phone': data['phone'] ?? user.phoneNumber,
          'collegeId': collegeId,
          'collegeCode': collegeCode,
          'registeredAt': FieldValue.serverTimestamp(),
        });
      });
    } on ClassesFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw ClassesFailure( 
        e.code == 'permission-denied'
            ? 'You do not have permission to register'
            : 'Could not register. Please try again.',
        code: e.code,
      );
    }
  }
}