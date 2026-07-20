/// Online/offline presence for a user.
///
/// Backed by Firestore rather than Realtime Database (see
/// ARCHITECTURE.md for the tradeoff this implies): presence is set
/// explicitly on app lifecycle transitions, not via a server-side
/// `onDisconnect` hook, so a killed process or lost connection can leave a
/// user showing "online" until `IsRecentlyActive`'s staleness check
/// (lastSeen older than a few minutes) corrects it.
abstract class PresenceRepository {
  Future<void> setOnline(String userId);

  Future<void> setOffline(String userId);

  /// Emits `true` while [userId] is online *and* their last heartbeat is
  /// recent — a stale "online" flag from a crashed session reads as
  /// offline once it's old enough.
  Stream<bool> watchIsOnline(String userId);
}
