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
  ClassesService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  Future<List<ClassItem>> fetchClasses() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const ClassesFailure('Session expired. Please login again.', code: 'no-user');
    }
    var college = '';
    try {
      final profile = await _firestore.collection(ServerConfig.usersCollection).doc(user.uid).get();
      college = (profile.data()?['college'] ?? '').toString().trim();
    } on FirebaseException {
      // Students can still browse general classes.
    }
    try {
      final snapshot = await _firestore.collection(ServerConfig.classesCollection).get();
      final items = <ClassItem>[];
      for (final doc in snapshot.docs) {
        final item = ClassItem.tryFromDoc(doc);
        if (item != null && item.isVisibleTo(college)) items.add(item);
      }
      items.sort((a, b) => a.startsAt.compareTo(b.startsAt));
      return items;
    } on FirebaseException catch (e) {
      final message = switch (e.code) {
        'permission-denied' => 'You do not have permission to view classes',
        'unavailable' || 'network-request-failed' => 'No internet connection',
        _ => 'Could not load classes',
      };
      throw ClassesFailure(message, code: e.code);
    }
  }
}
