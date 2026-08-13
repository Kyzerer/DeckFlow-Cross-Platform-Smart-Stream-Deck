import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_profile.dart';

class ProfileRepository {
  final FirebaseFirestore _firestore;

  ProfileRepository({
    FirebaseFirestore? firestore,
  })  : _firestore = firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) {
    return _firestore.collection('users').doc(uid);
  }

  Future<UserProfile?> getProfile(String uid) async {
    final snapshot = await _userDoc(uid).get();
    if (snapshot.exists && snapshot.data() != null) {
      return UserProfile.fromJson(snapshot.data()!);
    }
    return null;
  }

  Stream<UserProfile?> watchProfile(String uid) {
    return _userDoc(uid).snapshots().map((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        return UserProfile.fromJson(snapshot.data()!);
      }
      return null;
    });
  }

  Future<void> updateProfile(UserProfile profile) async {
    final doc = _userDoc(profile.uid);
    final snapshot = await doc.get();
    
    final Map<String, dynamic> data = profile.toJson();
    if (!snapshot.exists) {
      data['createdAt'] = FieldValue.serverTimestamp();
    } else {
      data.remove('createdAt');
    }
    
    await doc.set(data, SetOptions(merge: true));
  }
}
