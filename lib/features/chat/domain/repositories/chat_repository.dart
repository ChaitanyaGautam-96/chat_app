import 'dart:io';

import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/chat_user.dart';
import '../entities/conversation.dart';
import '../entities/message.dart';

abstract class ChatRepository {
  Stream<List<Conversation>> watchConversations(String userId);

  /// Case-insensitive prefix match on display name, for "start a new
  /// conversation." A real app at scale would want a dedicated search
  /// index (Algolia, Typesense, ...) — Firestore prefix queries are fine
  /// for a user base this app's scope implies.
  Future<Either<Failure, List<ChatUser>>> searchUsers({
    required String query,
    required String excludeUserId,
  });

  /// The most recent [limit] messages, newest-changes-first as Firestore
  /// reports them. Older history is paged in separately via
  /// [fetchOlderMessages] rather than raising this limit, so a long-lived
  /// chat doesn't turn into an ever-growing realtime listener.
  Stream<List<Message>> watchMessages(String conversationId, {int limit = 30});

  /// One-shot fetch of messages sent strictly before [before] — backs the
  /// "load more" pagination action, deliberately not a stream since
  /// history that's already been loaded doesn't need to update live.
  Future<Either<Failure, List<Message>>> fetchOlderMessages({
    required String conversationId,
    required DateTime before,
    int limit = 30,
  });

  /// [messageId] is generated client-side (a uuid) rather than left to
  /// Firestore, so the Cubit can show the message optimistically with
  /// [MessageStatus.sending] and reconcile it against the same id once the
  /// realtime listener reports it as written — no guessing which pending
  /// message a new snapshot corresponds to.
  Future<Either<Failure, Unit>> sendMessage({
    required String messageId,
    required String conversationId,
    required String senderId,
    String? text,
    String? imageUrl,
  });

  /// Re-sends a message that's sitting in [MessageStatus.failed].
  Future<Either<Failure, Unit>> retryMessage(Message message);

  Future<Either<Failure, Unit>> setTyping({
    required String conversationId,
    required String userId,
    required bool isTyping,
  });

  Future<Either<Failure, Unit>> markConversationRead({
    required String conversationId,
    required String userId,
  });

  /// Finds the existing 1:1 conversation between the two users, or creates
  /// one. Returns the conversation id either way.
  Future<Either<Failure, String>> createOrGetConversation({
    required String currentUserId,
    required String otherUserId,
  });

  Future<Either<Failure, String>> uploadImage({
    required String conversationId,
    required File file,
  });

  /// Looks up a single user's profile — conversation tiles use this to
  /// show the other participant's name/photo, since [Conversation] itself
  /// only stores participant ids.
  Future<Either<Failure, ChatUser>> getUser(String uid);
}
