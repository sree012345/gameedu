import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'package:game_edu/core/config/server_config.dart';
import 'package:game_edu/core/storage_method/upload_storage_methods.dart';
import 'package:game_edu/student_module/auth/data/college_model.dart';

import '../models/user_profile.dart';

class ProfileFailure implements Exception {
  const ProfileFailure(
    this.message, {
    this.code,
  });

  final String message;
  final String? code;

  @override
  String toString() => message;
}

class CreateProfileService {
  CreateProfileService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore =
           firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _doc(
    String uid,
  ) =>
      _firestore
          .collection(ServerConfig.usersCollection)
          .doc(uid);

  User _requireUser() {
    final user = _auth.currentUser;

    if (user == null) {
      throw const ProfileFailure(
        'Session expired. Please login again.',
        code: 'no-user',
      );
    }

    return user;
  }

  // ─────────────────────────────────────
  // Get existing user profile
  // ─────────────────────────────────────

  Future<UserProfile> getProfile() async {
    final user = _requireUser();

    try {
      final snapshot = await _doc(user.uid).get();

      return UserProfile.fromSources(
        user,
        snapshot.data(),
      );
    } on FirebaseException catch (e) {
      throw _map(
        e,
        'Could not fetch your profile',
      );
    }
  }

  // ─────────────────────────────────────
  // Fetch active colleges
  // ─────────────────────────────────────

  Future<List<CollegeModel>> fetchColleges() async {
    try {
      debugPrint(
        '========== FETCH COLLEGES START ==========',
      );

      debugPrint(
        'Collection: ${ServerConfig.collegesCollection}',
      );

      final snapshot = await _firestore
          .collection(ServerConfig.collegesCollection)
          .get();

      final colleges = snapshot.docs
          .map(CollegeModel.fromDoc)
          .where((college) => college.active)
          .toList();

      colleges.sort(
        (a, b) => a.name.toLowerCase().compareTo(
          b.name.toLowerCase(),
        ),
      );

      debugPrint(
        'Total colleges: ${snapshot.docs.length}',
      );

      debugPrint(
        'Active colleges: ${colleges.length}',
      );

      return colleges;
    } on FirebaseException catch (e) {
      debugPrint(
        'Fetch colleges error: ${e.code}',
      );

      throw ProfileFailure(
        e.code == 'permission-denied'
            ? 'Permission denied to access colleges'
            : 'Could not fetch colleges. Please try again.',
        code: e.code,
      );
    } catch (e) {
      debugPrint(
        'Fetch colleges error: $e',
      );

      throw const ProfileFailure(
        'Something went wrong while fetching colleges.',
      );
    }
  }

  // ─────────────────────────────────────
  // Upload profile photo
  // ─────────────────────────────────────

  Future<String> uploadPhoto({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final user = _requireUser();

    try {
      return await UploadStorageMethods()
          .uploadImageToStorage(
        '${ServerConfig.environment.name}_profile_photos/${user.uid}',
        bytes,
      );
    } on FirebaseException catch (e) {
      throw _map(
        e,
        'Could not upload your photo',
      );
    } catch (e) {
      throw ProfileFailure(
        e.toString().replaceFirst(
          'Exception: ',
          '',
        ),
      );
    }
  }

  // ─────────────────────────────────────
  // Save user profile
  // ─────────────────────────────────────

  Future<void> saveProfile(
    UserProfile profile, {
    String? photoUrl,
  }) async {
    final user = _requireUser();

    if (profile.college.trim().isEmpty ||
        profile.collegeId.trim().isEmpty ||
        profile.collegeCode.trim().isEmpty) {
      throw const ProfileFailure(
        'Please select a valid college',
        code: 'invalid-college',
      );
    }

    try {
      await _doc(user.uid).set({
        'fullName': profile.fullName,
        'gender': profile.gender?.value,

        if (photoUrl != null)
          'photoUrl': photoUrl,

        // College details
        'college': {
          'id': profile.collegeId,
          'name': profile.college,
          'code': profile.collegeCode,
        },

        'department': profile.department,
        'yearOfStudy': profile.yearOfStudy,
        'studentId': profile.studentId,
        'interests': profile.interests,
        'skillLevel': profile.skillLevel.value,
        'onboardingCompleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint(
        'Profile saved successfully',
      );
    } on FirebaseException catch (e) {
      throw _map(
        e,
        'Could not save your profile',
      );
    }

    // Update Firebase Auth display name.
    try {
      await user.updateDisplayName(
        profile.fullName,
      );
    } catch (_) {}
  }

  // ─────────────────────────────────────
  // Skip profile creation
  // ─────────────────────────────────────

  Future<void> skip() async {
    final user = _requireUser();

    try {
      await _doc(user.uid).set({
        'onboardingCompleted': true,
        'profileSkipped': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      throw _map(
        e,
        'Could not skip right now. Please try again.',
      );
    }
  }

  // ─────────────────────────────────────
  // Error handling
  // ─────────────────────────────────────

  ProfileFailure _map(
    FirebaseException e,
    String fallback,
  ) {
    switch (e.code) {
      case 'permission-denied':
      case 'unauthorized':
        return ProfileFailure(
          'You do not have permission to do this',
          code: e.code,
        );

      case 'unavailable':
      case 'network-request-failed':
        return ProfileFailure(
          'No internet connection',
          code: e.code,
        );

      default:
        return ProfileFailure(
          fallback,
          code: e.code,
        );
    }
  }
}