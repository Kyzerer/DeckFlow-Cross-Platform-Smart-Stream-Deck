import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:deckflow_mobile/presentation/providers/auth_provider.dart';

class FakeFirebaseAuth extends Fake implements FirebaseAuth {
  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    if (email.isEmpty) {
      throw FirebaseAuthException(code: 'invalid-email', message: 'Bad email');
    }
    return;
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    return FakeUserCredential();
  }
}

class FakeUserCredential extends Fake implements UserCredential {
  @override
  User get user => FakeUser();
}

class FakeUser extends Fake implements User {
  @override
  String get email => 'test@example.com';
  @override
  String get displayName => 'Test User';
}

void main() {
  group('Firebase Auth Provider Unit Tests', () {
    test('AuthService and authServiceProvider resolve correctly', () {
      final fakeAuth = FakeFirebaseAuth();
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWith((ref) => AuthService(auth: fakeAuth)),
        ],
      );
      addTearDown(container.dispose);

      final authService = container.read(authServiceProvider);
      expect(authService, isNotNull);
      expect(authService, isA<AuthService>());
    });

    test('authStateProvider defaults to loading state initially', () {
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith((ref) => const Stream.empty()),
        ],
      );
      addTearDown(container.dispose);

      final authState = container.read(authStateProvider);
      expect(authState, const AsyncValue<User?>.loading());
    });

    test('AuthService sendPasswordResetEmail succeeds for valid email', () async {
      final fakeAuth = FakeFirebaseAuth();
      final authService = AuthService(auth: fakeAuth);

      await expectLater(
        authService.sendPasswordResetEmail('test@example.com'),
        completes,
      );
    });

    test('AuthService sendPasswordResetEmail throws for invalid email', () async {
      final fakeAuth = FakeFirebaseAuth();
      final authService = AuthService(auth: fakeAuth);

      await expectLater(
        authService.sendPasswordResetEmail(''),
        throwsA(isA<String>().having((s) => s, 'message', contains('badly formatted'))),
      );
    });
  });
}
