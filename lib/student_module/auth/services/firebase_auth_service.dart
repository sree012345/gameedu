import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:game_edu/core/config/server_config.dart';
import 'package:game_edu/student_module/auth/data/college_model.dart';
import 'package:game_edu/student_module/auth/data/user_model.dart';

/// Friendly error thrown by FirebaseAuthService.
class AuthFailure implements Exception {
  const AuthFailure(this.message, {this.code});

  final String message;
  final String? code;

  bool get isInvalidOtp =>
      code == 'invalid-verification-code';

  @override
  String toString() => message;
}

/// Result of send OTP.
class PhoneOtpResult {
  const PhoneOtpResult({
    required this.verificationId,
    this.resendToken,
  });

  final String verificationId;
  final int? resendToken;
}

/// Firebase authentication and user profile service.
class FirebaseAuthService {
  FirebaseAuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  User? get currentUser => _auth.currentUser;

  // ─────────────────────────────────────
  // Email Login
  // ─────────────────────────────────────

  Future<User> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

     return await _requireActiveUser(result.user);
    } on FirebaseAuthException catch (e) {
      throw _map(e);
    }
  }

  // ─────────────────────────────────────
  // Email Registration
  // ─────────────────────────────────────

  Future<User> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final result =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = _requireUser(result.user);

      if (displayName != null &&
          displayName.isNotEmpty) {
        await user.updateDisplayName(displayName);
      }

      return user;
    } on FirebaseAuthException catch (e) {
      throw _map(e);
    }
  }

  // ─────────────────────────────────────
  // Send Phone OTP
  // ─────────────────────────────────────

  Future<PhoneOtpResult> sendOtp({
    required String phoneNumber,
    int? resendToken,
  }) async {
    final completer = Completer<PhoneOtpResult>();

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        forceResendingToken: resendToken,
        timeout: const Duration(seconds: 60),

        verificationCompleted: (_) {},

        verificationFailed: (e) {
          if (!completer.isCompleted) {
            completer.completeError(_map(e));
          }
        },

        codeSent: (verificationId, token) {
          if (!completer.isCompleted) {
            completer.complete(
              PhoneOtpResult(
                verificationId: verificationId,
                resendToken: token,
              ),
            );
          }
        },

        codeAutoRetrievalTimeout: (verificationId) {
          if (!completer.isCompleted) {
            completer.complete(
              PhoneOtpResult(
                verificationId: verificationId,
              ),
            );
          }
        },
      );
    } on FirebaseAuthException catch (e) {
      throw _map(e);
    }

    return completer.future.timeout(
      const Duration(seconds: 70),
      onTimeout: () {
        throw const AuthFailure(
          'Request timed out. Please try again.',
        );
      },
    );
  }

  // ─────────────────────────────────────
  // Verify Phone OTP
  // ─────────────────────────────────────

  Future<User> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      final result = await _auth.signInWithCredential(
        credential,
      );

     return await _requireActiveUser(result.user);
    } on FirebaseAuthException catch (e) {
      throw _map(e);
    }
  }

  // ─────────────────────────────────────
  // Save User Profile
  // ─────────────────────────────────────
Future<void> saveUserProfile({
  required String uid,
  required String fullName,
  required String college,
  required String collegeId,
  required String collegeCode,
  required String studentId,
  String? email,
  String? phone,
}) async {
  try {
    debugPrint('===== SAVE PROFILE START =====');
    debugPrint('COLLECTION= "${ServerConfig.usersCollection}"');
    debugPrint('PARAM UID = "$uid"');
    debugPrint('AUTH UID  = "${_auth.currentUser?.uid}"');

    if (college.trim().isEmpty ||
        collegeId.trim().isEmpty ||
        collegeCode.trim().isEmpty) {
      throw const AuthFailure('Please select a valid college',
          code: 'invalid-college');
    }

    if (_auth.currentUser?.uid != uid) {
      throw const AuthFailure('Please sign in again',
          code: 'unauthenticated');
    }

    final userRef =
        _firestore.collection(ServerConfig.usersCollection).doc(uid);
    debugPrint('PATH      = ${userRef.path}');

    // Safe fields only. No role / isActive / onboardingCompleted here.
    final data = <String, dynamic>{
      'fullName': fullName.trim(),
      'college': <String, dynamic>{
        'id': collegeId.trim(),
        'name': college.trim(),
        'code': collegeCode.trim(),
      },
      'studentId': studentId.trim(),
      'email': email?.trim(),
      'phone': phone?.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      final existing = snapshot.data() ?? <String, dynamic>{};
      debugPrint('EXISTS    = ${snapshot.exists}');
      debugPrint('EXISTING  = $existing');

      // A document with only pushToken (no role) is still a new profile.
      final isNewProfile = !existing.containsKey('role');

      if (isNewProfile) {
        final newData = <String, dynamic>{
          ...data,
          if (!snapshot.exists) 'createdAt': FieldValue.serverTimestamp(),
          if (!existing.containsKey('onboardingCompleted'))
            'onboardingCompleted': false,
          'role': UserModel.studentRole,
          'isActive': true, 
        };
        debugPrint('BRANCH    = CREATE, keys = ${newData.keys.toList()}');
        transaction.set(userRef, newData, SetOptions(merge: true));
        return;
      }

      final update = <String, dynamic>{...data};

      if ((existing['role'] ?? '').toString().toLowerCase() == 'faculty') {
        update.remove('college');
      }

      debugPrint('BRANCH    = UPDATE, keys = ${update.keys.toList()}');
      transaction.update(userRef, update);
    });

    debugPrint('===== SAVE PROFILE SUCCESS =====');
  } on FirebaseException catch (e) {
    debugPrint('===== SAVE PROFILE FAILED =====');
    debugPrint('CODE    = ${e.code}');
    debugPrint('MESSAGE = ${e.message}');
    throw AuthFailure('Could not save your profile', code: e.code);
  }
}
  // ─────────────────────────────────────
  // Fetch Colleges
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
          .map((doc) => CollegeModel.fromDoc(doc))
          .where((college) => college.active)
          .toList();

      // Sort colleges alphabetically.
      colleges.sort(
        (a, b) => a.name.toLowerCase().compareTo(
          b.name.toLowerCase(),
        ),
      );

      debugPrint(
        'Total documents: ${snapshot.docs.length}',
      );

      debugPrint(
        'Active colleges: ${colleges.length}',
      );

      debugPrint(
        'Colleges fetched successfully',
      );

      return colleges;
    } on FirebaseException catch (e) {
      debugPrint(
        'Firestore error code: ${e.code}',
      );

      debugPrint(
        'Firestore error message: ${e.message}',
      );

      throw AuthFailure(
        e.code == 'permission-denied'
            ? 'Permission denied to access colleges'
            : 'Could not fetch colleges. Please try again.',
        code: e.code,
      );
    } catch (e) {
      debugPrint(
        'Fetch colleges error: $e',
      );

      throw const AuthFailure(
        'Something went wrong while fetching colleges.',
      );
    }
  }

  // ─────────────────────────────────────
  // Sign Out
  // ─────────────────────────────────────

  Future<void> signOut() => _auth.signOut();

  // ─────────────────────────────────────
  // User Validation
  // ─────────────────────────────────────

  User _requireUser(User? user) {
    if (user == null) {
      throw const AuthFailure(
        'Something went wrong. Please try again.',
      );
    }

    return user;
  }

  // ─────────────────────────────────────
  // Firebase Error Handling
  // ─────────────────────────────────────

  AuthFailure _map(FirebaseAuthException e) {
    final String message;

    switch (e.code) {
      case 'invalid-email':
        message = 'Enter a valid email address';

      case 'user-disabled':
        message = 'This account has been disabled';

      case 'user-not-found':
        message = 'No account found. Please register first';

      case 'wrong-password':
      case 'invalid-credential':
        message = 'Incorrect email or password';

      case 'email-already-in-use':
        message = 'An account already exists with this email';

      case 'weak-password':
        message = 'Password is too weak';

      case 'invalid-phone-number':
        message = 'Enter a valid mobile number';

      case 'invalid-verification-code':
        message = 'Incorrect OTP. Please try again.';

      case 'session-expired':
      case 'code-expired':
        message = 'OTP expired. Please resend a new one';

      case 'too-many-requests':
        message = 'Too many attempts. Please try again later';

      case 'quota-exceeded':
        message = 'SMS limit reached. Please try again later';

      case 'network-request-failed':
        message = 'No internet connection';

      case 'operation-not-allowed':
        message = 'This sign-in method is not enabled';

      default:
        message =
            e.message ?? 'Something went wrong. Please try again.';
    }

    return AuthFailure(
      message,
      code: e.code,
    );
  }

  Future<User> _requireActiveUser(User? firebaseUser) async {
  final user = _requireUser(firebaseUser);

  try {
    final profile = await _firestore
        .collection(ServerConfig.usersCollection)
        .doc(user.uid)
        .get(const GetOptions(source: Source.server));

    final data = profile.data();

    // A first-time user can continue to profile setup.
    if (data == null) {
      return user;
    }

    final userProfile = UserModel.fromMap(user.uid, data);

    if (userProfile.isActive) {
      return user;
    }
  } on FirebaseException {
    await _auth.signOut();
    throw const AuthFailure(
      'Could not verify your account status. Please try again.',
      code: 'profile-check-failed',
    );
  }

  await _auth.signOut();
  throw const AuthFailure(
    'Your account is inactive. Please contact your administrator.',
    code: 'account-inactive',
  );
}
}