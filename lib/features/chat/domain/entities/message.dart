import 'package:equatable/equatable.dart';

enum MessageStatus {
  /// Written optimistically to the local UI, not yet confirmed by Firestore.
  sending,
  sent,

  /// The write failed (offline, permission error, ...) — the UI shows a
  /// retry affordance instead of silently dropping it.
  failed,
}

class Message extends Equatable {
  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.sentAt,
    required this.status,
    this.text,
    this.imageUrl,
    this.readBy = const [],
  }) : assert(
         text != null || imageUrl != null,
         'A message needs text, an image, or both.',
       );

  final String id;
  final String conversationId;
  final String senderId;
  final DateTime sentAt;
  final MessageStatus status;
  final String? text;
  final String? imageUrl;

  /// User ids that have read this message — used to render read receipts.
  final List<String> readBy;

  bool get isImage => imageUrl != null;

  Message copyWith({MessageStatus? status, List<String>? readBy}) {
    return Message(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      sentAt: sentAt,
      status: status ?? this.status,
      text: text,
      imageUrl: imageUrl,
      readBy: readBy ?? this.readBy,
    );
  }

  @override
  List<Object?> get props => [
    id,
    conversationId,
    senderId,
    sentAt,
    status,
    text,
    imageUrl,
    readBy,
  ];
}
