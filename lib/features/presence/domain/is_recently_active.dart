/// Decides whether a user's `isOnline` flag should actually be trusted.
///
/// This is the one piece of real domain logic in the presence feature —
/// everything else is plain reads/writes — so it's a pure, unit-tested
/// function rather than inline arithmetic in the repository.
class IsRecentlyActive {
  const IsRecentlyActive({this.staleAfter = const Duration(minutes: 2)});

  final Duration staleAfter;

  bool call({
    required bool isOnlineFlag,
    required DateTime? lastSeen,
    required DateTime now,
  }) {
    if (!isOnlineFlag || lastSeen == null) return false;
    return now.difference(lastSeen) < staleAfter;
  }
}
