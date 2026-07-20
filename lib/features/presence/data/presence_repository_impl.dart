import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/is_recently_active.dart';
import '../domain/presence_repository.dart';

class PresenceRepositoryImpl implements PresenceRepository {
  PresenceRepositoryImpl({
    required FirebaseFirestore firestore,
    IsRecentlyActive isRecentlyActive = const IsRecentlyActive(),
  }) : _firestore = firestore,
       _isRecentlyActive = isRecentlyActive;

  final FirebaseFirestore _firestore;
  final IsRecentlyActive _isRecentlyActive;

  DocumentReference<Map<String, Object?>> _doc(String userId) =>
      _firestore.collection('users').doc(userId);

  @override
  Future<void> setOnline(String userId) {
    return _doc(userId).set({
      'isOnline': true,
      'lastSeen': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> setOffline(String userId) {
    return _doc(userId).set({
      'isOnline': false,
      'lastSeen': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  @override
  Stream<bool> watchIsOnline(String userId) {
    return _doc(userId).snapshots().map((snap) {
      final data = snap.data();
      if (data == null) return false;
      return _isRecentlyActive(
        isOnlineFlag: data['isOnline'] as bool? ?? false,
        lastSeen: (data['lastSeen'] as Timestamp?)?.toDate(),
        now: DateTime.now(),
      );
    });
  }
}
