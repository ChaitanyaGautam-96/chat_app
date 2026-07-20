import 'package:chat_app/features/presence/domain/is_recently_active.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const isRecentlyActive = IsRecentlyActive();
  final now = DateTime(2026, 1, 1, 12);

  test('returns false when the online flag itself is false', () {
    final result = isRecentlyActive(
      isOnlineFlag: false,
      lastSeen: now,
      now: now,
    );
    expect(result, isFalse);
  });

  test('returns false when lastSeen is missing', () {
    final result = isRecentlyActive(isOnlineFlag: true, lastSeen: null, now: now);
    expect(result, isFalse);
  });

  test('returns true when online and the heartbeat is fresh', () {
    final result = isRecentlyActive(
      isOnlineFlag: true,
      lastSeen: now.subtract(const Duration(seconds: 30)),
      now: now,
    );
    expect(result, isTrue);
  });

  test('returns false once the heartbeat is older than the stale window', () {
    final result = isRecentlyActive(
      isOnlineFlag: true,
      lastSeen: now.subtract(const Duration(minutes: 3)),
      now: now,
    );
    expect(result, isFalse);
  });

  test('is exclusive at exactly the stale boundary', () {
    final result = isRecentlyActive(
      isOnlineFlag: true,
      lastSeen: now.subtract(const Duration(minutes: 2)),
      now: now,
    );
    expect(result, isFalse);
  });
}
