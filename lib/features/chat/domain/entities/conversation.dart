import 'package:equatable/equatable.dart';

/// A 1:1 conversation between exactly two participants.
///
/// Group chat is explicitly out of scope for this pass (see
/// ARCHITECTURE.md) — `participantIds` is modeled as a list rather than a
/// fixed pair so extending to group chat later doesn't require a schema
/// migration, but nothing in this app's logic assumes more than two.
class Conversation extends Equatable {
  const Conversation({
    required this.id,
    required this.participantIds,
    this.lastMessageText,
    this.lastMessageAt,
    this.typingUserIds = const [],
  });

  final String id;
  final List<String> participantIds;
  final String? lastMessageText;
  final DateTime? lastMessageAt;
  final List<String> typingUserIds;

  String otherParticipant(String currentUserId) {
    return participantIds.firstWhere((id) => id != currentUserId);
  }

  bool isOtherUserTyping(String currentUserId) {
    return typingUserIds.any((id) => id != currentUserId);
  }

  @override
  List<Object?> get props => [
    id,
    participantIds,
    lastMessageText,
    lastMessageAt,
    typingUserIds,
  ];
}
