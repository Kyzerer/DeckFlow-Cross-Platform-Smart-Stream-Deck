import 'dart:io' show Platform;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart' as mobile;
import 'package:google_sign_in_all_platforms/google_sign_in_all_platforms.dart' as desktop;

/// Provider for watching the active Firebase authentication user state.
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges().map((user) {
    print('[AUTH-STATE] mobile authStateProvider emitted: ${user?.uid}');
    return user;
  });
});

/// Provider for accessing authentication methods.
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

class AuthService {
  final FirebaseAuth _auth;
  mobile.GoogleSignIn? _mobileGoogleSignIn;
  desktop.GoogleSignIn? _desktopGoogleSignIn;

  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  /// Get the current logged-in user, if any.
  User? get currentUser => _auth.currentUser;

  /// Sign in with email and password.
  /// Throws user-friendly String message if Firebase exception occurs.
  Future<UserCredential> signIn(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'Failed to sign in. Please try again.';
    }
  }

  /// Sign up with email, display name, and password.
  /// Throws user-friendly String message if Firebase exception occurs.
  Future<UserCredential> signUp({
    required String email,
    required String displayName,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (credential.user != null) {
        await credential.user!.updateDisplayName(displayName);
        await credential.user!.reload();
      }
      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'Failed to create account. Please try again.';
    }
  }

  /// Sign in with Google (supports Web, Mobile, and Windows).
  /// Throws user-friendly String message if authentication fails.
  Future<UserCredential> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        return await _auth.signInWithPopup(provider);
      } else if (Platform.isAndroid || Platform.isIOS) {
        _mobileGoogleSignIn ??= mobile.GoogleSignIn(
          serverClientId: 'YOUR_GOOGLE_CLIENT_ID',
        );
        final googleUser = await _mobileGoogleSignIn!.signIn();
        if (googleUser == null) {
          throw 'Google sign-in was cancelled.';
        }
        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        return await _auth.signInWithCredential(credential);
      } else if (Platform.isWindows || Platform.isMacOS) {
        _desktopGoogleSignIn ??= desktop.GoogleSignIn(
          params: const desktop.GoogleSignInParams(
            clientId: 'YOUR_GOOGLE_CLIENT_ID',
            clientSecret: 'YOUR_GOOGLE_CLIENT_SECRET',
            scopes: ['email', 'profile', 'openid'],
          ),
        );
        final credentials = await _desktopGoogleSignIn!.signIn();
        if (credentials == null) {
          throw 'Google sign-in was cancelled.';
        }
        final credential = GoogleAuthProvider.credential(
          accessToken: credentials.accessToken,
          idToken: credentials.idToken,
        );
        return await _auth.signInWithCredential(credential);
      } else {
        throw 'Google Sign-In is not supported on this platform.';
      }
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      if (e is String) rethrow;
      throw 'Google sign-in failed: $e';
    }
  }

  /// Send a password reset email.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'Failed to send password reset email. Please try again.';
    }
  }

  /// Sign out the current user.
  Future<void> signOut() async {
    await _auth.signOut();
    try {
      if (kIsWeb) {
        // Handled automatically by FirebaseAuth
      } else if (Platform.isAndroid || Platform.isIOS) {
        _mobileGoogleSignIn ??= mobile.GoogleSignIn(
          serverClientId: 'YOUR_GOOGLE_CLIENT_ID',
        );
        await _mobileGoogleSignIn!.signOut();
      } else if (Platform.isWindows || Platform.isMacOS) {
        _desktopGoogleSignIn ??= desktop.GoogleSignIn(
          params: const desktop.GoogleSignInParams(
            clientId: 'YOUR_GOOGLE_CLIENT_ID',
            clientSecret: 'YOUR_GOOGLE_CLIENT_SECRET',
            scopes: ['email', 'profile', 'openid'],
          ),
        );
        await _desktopGoogleSignIn!.signOut();
      }
    } catch (e) {
      debugPrint('Error signing out Google client: $e');
    }
  }

  /// Translate Firebase Auth codes into human-readable error messages.
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'The email address is badly formatted.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'Invalid email or password.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'The password is too weak (must be at least 6 characters).';
      case 'operation-not-allowed':
        return 'This authentication method is not enabled in Firebase Console.';
      default:
        return e.message ?? 'An unknown error occurred.';
    }
  }
}
