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
}