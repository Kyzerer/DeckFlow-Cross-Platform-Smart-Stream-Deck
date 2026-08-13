import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_provider.dart';
import '../../data/models/user_profile.dart';
import '../../data/repositories/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository();
});

final profileProvider = StreamProvider<UserProfile?>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  if (user == null) {
    debugPrint("profileProvider: User is null");
    return Stream.value(null);
  }
  final repo = ref.watch(profileRepositoryProvider);
  debugPrint("profileProvider: Watching Firestore profile for uid: ${user.uid}");
  return repo.watchProfile(user.uid).handleError((err) {
    debugPrint("profileProvider: Error in Firestore stream: $err");
  }).map((profile) {
    debugPrint("profileProvider: Received profile from Firestore: name=${profile?.displayName}, hasPhoto=${profile?.photoBase64 != null}");
    return profile;
  });
});
