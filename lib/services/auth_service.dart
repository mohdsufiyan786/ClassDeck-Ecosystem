import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/constants/app_constants.dart';

class AuthService {
  /// Classic Google Sign-In (v6). Do not use Firebase `signInWithProvider` for
  /// Google on Android — that path tries Play Integrity/reCAPTCHA and surfaces
  /// "There was an error while trying to get your package certificate hash."
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: AppConstants.googleWebClientId,
    scopes: const <String>['email', 'profile'],
  );

  Future<UserCredential> signInWithGoogle() async {
    if (kIsWeb) {
      return FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
    }

    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      throw FirebaseAuthException(
        code: 'canceled',
        message: 'Sign-in cancelled.',
      );
    }

    final googleAuth = await googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-id-token',
        message: 'Google did not return an ID token. Check the Web client ID and SHA-1 in Firebase.',
      );
    }

    return FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: idToken,
      ),
    );
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (e, st) {
      debugPrint('Google signOut: $e\n$st');
    }
    await FirebaseAuth.instance.signOut();
  }
}
