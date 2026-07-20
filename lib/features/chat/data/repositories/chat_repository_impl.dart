import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/chat_user.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../models/conversation_mapper.dart';
import '../models/message_mapper.dart';

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl({
    required FirebaseFirestore firestore,
    required FirebaseStorage storage,
  }) : _firestore = firestore,
       _storage = storage;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  CollectionReference<Map<String, Object?>> get _conversations =>
      _firestore.collection('conversations');

  CollectionReference<Map<String, Object?>> _messages(String conversationId) =>
      _conversations.doc(conversationId).collection('messages');

  @override
  Future<Either<Failure, ChatUser>> getUser(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) return left(const ServerFailure('User not found.'));
      return right(
        ChatUser(
          uid: uid,
          displayName: data['displayName'] as String? ?? 'User',
          photoUrl: data['photoUrl'] as String?,
        ),
      );
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<ChatUser>>> searchUsers({
    required String query,
    required String excludeUserId,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return right(const []);
    try {
      // Prefix match via a range query: any name starting with `trimmed`
      // sorts between the query itself and the query with a trailing
      // "highest possible character" appended.
      final snap = await _firestore
          .collection('users')
          .orderBy('displayName')
          .startAt([trimmed])
          .endAt(['$trimmed'])
          .limit(20)
          .get();
      final users = snap.docs
          .where((doc) => doc.id != excludeUserId)
          .map(
            (doc) => ChatUser(
              uid: doc.id,
              displayName: doc.data()['displayName'] as String? ?? 'User',
              photoUrl: doc.data()['photoUrl'] as String?,
            ),
          )
          .toList();
      return right(users);
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Stream<List<Conversation>> watchConversations(String userId) {
    return _conversations
        .where('participantIds', arrayContains: userId)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(conversationFromFirestore).toList());
  }

  @override
  Stream<List<Message>> watchMessages(String conversationId, {int limit = 30}) {
    return _messages(conversationId)
        .orderBy('sentAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(messageFromFirestore).toList());
  }

  @override
  Future<Either<Failure, List<Message>>> fetchOlderMessages({
    required String conversationId,
    required DateTime before,
    int limit = 30,
  }) async {
    try {
      final snap = await _messages(conversationId)
          .orderBy('sentAt', descending: true)
          .where('sentAt', isLessThan: Timestamp.fromDate(before))
          .limit(limit)
          .get();
      return right(snap.docs.map(messageFromFirestore).toList());
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, Unit>> sendMessage({
    required String messageId,
    required String conversationId,
    required String senderId,
    String? text,
    String? imageUrl,
  }) async {
    final now = DateTime.now();
    final message = Message(
      id: messageId,
      conversationId: conversationId,
      senderId: senderId,
      sentAt: now,
      status: MessageStatus.sent,
      text: text,
      imageUrl: imageUrl,
    );
    try {
      final batch = _firestore.batch()
        ..set(_messages(conversationId).doc(messageId), message.toFirestore())
        ..update(_conversations.doc(conversationId), {
          'lastMessageText': text ?? '📷 Photo',
          'lastMessageAt': Timestamp.fromDate(now),
          // Sending a message implicitly stops typing — avoids a stale
          // "typing..." indicator lingering after the message lands.
          'typingUserIds': FieldValue.arrayRemove([senderId]),
        });
      await batch.commit();
      return right(unit);
    } catch (e) {
      return left(NetworkFailure('Message could not be sent: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> retryMessage(Message message) {
    return sendMessage(
      messageId: message.id,
      conversationId: message.conversationId,
      senderId: message.senderId,
      text: message.text,
      imageUrl: message.imageUrl,
    );
  }

  @override
  Future<Either<Failure, Unit>> setTyping({
    required String conversationId,
    required String userId,
    required bool isTyping,
  }) async {
    try {
      await _conversations.doc(conversationId).update({
        'typingUserIds': isTyping
            ? FieldValue.arrayUnion([userId])
            : FieldValue.arrayRemove([userId]),
      });
      return right(unit);
    } catch (e) {
      // Typing status is best-effort UI polish — never worth surfacing an
      // error banner over, so this is deliberately swallowed rather than
      // propagated as a Failure the Cubit would have to handle.
      return right(unit);
    }
  }

  @override
  Future<Either<Failure, Unit>> markConversationRead({
    required String conversationId,
    required String userId,
  }) async {
    try {
      // Filtered client-side rather than with a Firestore `where` clause on
      // senderId: a composite index (inequality + orderBy sentAt) isn't
      // worth requiring just for this, and the last 50 messages is a small
      // enough read either way.
      final recent = await _messages(conversationId)
          .orderBy('sentAt', descending: true)
          .limit(50)
          .get();
      final batch = _firestore.batch();
      for (final doc in recent.docs) {
        final data = doc.data();
        final senderId = (data['senderId'] as String?)!;
        final readBy = List<String>.from(data['readBy'] as List? ?? const []);
        if (senderId != userId && !readBy.contains(userId)) {
          batch.update(doc.reference, {
            'readBy': FieldValue.arrayUnion([userId]),
          });
        }
      }
      await batch.commit();
      return right(unit);
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> createOrGetConversation({
    required String currentUserId,
    required String otherUserId,
  }) async {
    try {
      final existing = await _conversations
          .where('participantIds', arrayContains: currentUserId)
          .get();
      for (final doc in existing.docs) {
        final participants = List<String>.from(
          (doc.data()['participantIds'] as List?)!,
        );
        if (participants.contains(otherUserId)) {
          return right(doc.id);
        }
      }
      final created = await _conversations.add({
        'participantIds': [currentUserId, otherUserId],
        'lastMessageText': null,
        'lastMessageAt': Timestamp.now(),
        'typingUserIds': <String>[],
      });
      return right(created.id);
    } catch (e) {
      return left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> uploadImage({
    required String conversationId,
    required File file,
  }) async {
    try {
      final ref = _storage.ref('chat_images/$conversationId/${const Uuid().v4()}.jpg');
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      return right(url);
    } catch (e) {
      return left(NetworkFailure('Image upload failed: $e'));
    }
  }
}
