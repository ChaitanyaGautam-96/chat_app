import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/message.dart';

extension MessageMapper on Message {
  Map<String, Object?> toFirestore() {
    return {
      'conversationId': conversationId,
      'senderId': senderId,
      'sentAt': Timestamp.fromDate(sentAt),
      'text': text,
      'imageUrl': imageUrl,
      'readBy': readBy,
    };
  }
}

Message messageFromFirestore(DocumentSnapshot<Map<String, Object?>> doc) {
  final data = doc.data()!;
  return Message(
    id: doc.id,
    conversationId: (data['conversationId'] as String?)!,
    senderId: (data['senderId'] as String?)!,
    sentAt: (data['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    status: MessageStatus.sent,
    text: data['text'] as String?,
    imageUrl: data['imageUrl'] as String?,
    readBy: List<String>.from(data['readBy'] as List? ?? const []),
  );
}
