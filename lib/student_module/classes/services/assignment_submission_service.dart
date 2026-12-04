import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:game_edu/core/config/server_config.dart';

import '../models/submission_model.dart';

class SubmissionFailure implements Exception {
  const SubmissionFailure(this.message);
  final String message;
}

class AssignmentSubmissionService {
  AssignmentSubmissionService({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance,
       _auth = auth ?? FirebaseAuth.instance {
    // fail reasonably fast when offline, so the student can retry
    _storage.setMaxUploadRetryTime(const Duration(seconds: 30));
  }

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw const SubmissionFailure('Please sign in again');
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _lesson(String c, String l) =>
      _firestore
          .collection(ServerConfig.classesCollection)
          .doc(c)
          .collection('lessons')
          .doc(l);

  /// Emits null only when the SERVER confirms there is no submission.
  Stream<AssignmentSubmission?> watchSubmission(String classId, String lessonId) {
    return _lesson(classId, lessonId)
        .collection('submissions')
        .doc(_uid)
        .snapshots(includeMetadataChanges: true)
        .where((s) => s.exists || !s.metadata.isFromCache)
        .map((s) {
          final data = s.data();
          return data == null ? null : AssignmentSubmission.fromMap(data);
        });
  }

  /// Only published results are queried, so drafts stay hidden.
  Stream<TeacherResult?> watchResult(String classId, String lessonId) {
    return _lesson(classId, lessonId)
        .collection('results')
        .where('studentId', isEqualTo: _uid)
        .where('published', isEqualTo: true)
        .limit(1)
        .snapshots()
        .map((q) => q.docs.isEmpty
            ? null
            : TeacherResult.tryParse(q.docs.first.data()));
  }

  /// Uploads the file, then saves the submission record.
  /// Returns only when BOTH succeeded.
  Future<AssignmentSubmission> submit({
    required String classId,
    required String lessonId,
    required PickedWork work,
    required void Function(double progress) onProgress,
  }) async {
    final uid = _uid;
    try {
      final file = File(work.path);
      if (!await file.exists()) {
        throw const SubmissionFailure(
          'The file is no longer available. Please select it again',
        );
      }

      final safeName = work.name.replaceAll(RegExp(r'[^\w.\-]'), '_');
      final storagePath =
          '${ServerConfig.classesCollection}/$classId/lessons/$lessonId/'
          'submissions/$uid/${DateTime.now().millisecondsSinceEpoch}_$safeName';

      final task = _storage.ref(storagePath).putFile(file);
      final progress = task.snapshotEvents.listen(
        (s) {
          if (s.totalBytes > 0) onProgress(s.bytesTransferred / s.totalBytes);
        },
        onError: (_) {}, // the error is thrown by `await task`
      );
      try {
        await task;
      } finally {
        await progress.cancel();
      }

      final doc = _lesson(classId, lessonId).collection('submissions').doc(uid);

      // a transaction fails when offline instead of queueing the write
      final existing = await _firestore.runTransaction((tx) async {
        final snapshot = await tx.get(doc);
        if (snapshot.exists) return snapshot.data();
        tx.set(doc, {
          'studentId': uid,
          'fileName': work.name,
          'filePath': storagePath,
          'fileSize': work.size,
          'submittedAt': FieldValue.serverTimestamp(),
        });
        return null;
      });

      return existing != null
          ? AssignmentSubmission.fromMap(existing)
          : AssignmentSubmission(
              fileName: work.name,
              submittedAt: DateTime.now(),
            );
    } on SubmissionFailure {
      rethrow;
    } on FirebaseException catch (e) {
      throw SubmissionFailure(
        e.code == 'unauthorized' || e.code == 'permission-denied'
            ? 'You do not have permission to submit this assignment'
            : 'Upload failed. Check your connection and retry',
      );
    } catch (_) {
      throw const SubmissionFailure('Upload failed. Please retry');
    }
  }
}