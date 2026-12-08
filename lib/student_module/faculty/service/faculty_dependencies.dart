import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'faculty_service.dart';

/// Creates the faculty login on a second Firebase app instance, so the HOD
/// stays signed in. If you have a Cloud Function for this, call it here.
class FacultyAccountProvisioner {
  static const _appName = 'facultyProvisioning';

  Future<String> createOrLink({
    required String email,
    required String password,
    required String fullName,
    // Saved in Firestore only: Auth needs OTP verification to set a phone.
    required String phone,
  }) async {
    final app = Firebase.apps.any((a) => a.name == _appName)
        ? Firebase.app(_appName)
        : await Firebase.initializeApp(
            name: _appName,
            options: Firebase.app().options,
          );
    final auth = FirebaseAuth.instanceFor(app: app);
    try {
      UserCredential result;
      try {
        result = await auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        await result.user!.updateDisplayName(fullName);
      } on FirebaseAuthException catch (e) {
        if (e.code != 'email-already-in-use') rethrow;
        // Link the existing account. This needs its current password.
        result = await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
      return result.user!.uid;
    } on FirebaseAuthException catch (e) {
      throw FacultyException(switch (e.code) {
        'wrong-password' ||
        'invalid-credential' =>
          'This email already has an account. Enter its current password.',
        'weak-password' => 'Choose a stronger password.',
        'invalid-email' => 'Enter a valid email address.',
        'operation-not-allowed' =>
          'Enable Email/Password sign-in in Firebase Authentication.',
        _ => 'Could not create the login (${e.code}).',
      });
    } finally {
      await auth.signOut();
    }
  }
}