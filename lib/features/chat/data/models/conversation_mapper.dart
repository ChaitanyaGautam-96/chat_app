import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/conversation.dart';

Conversation conversationFromFirestore(
  DocumentSnapshot<Map<String, Object?>> doc,
) {
  final data = doc.data()!;
  return Conversation(
    id: doc.id,
    participantIds: List<String>.from((data['participantIds'] as List?)!),
    lastMessageText: data['lastMessageText'] as String?,
    lastMessageAt: (data['lastMessageAt'] as Timestamp?)?.toDate(),
    typingUserIds: List<String>.from(data['typingUserIds'] as List? ?? const []),
  );
}
