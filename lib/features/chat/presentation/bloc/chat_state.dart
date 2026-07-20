import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/message.dart';

class ChatState extends Equatable {
  const ChatState({
    this.messages = const [],
    this.isLoading = true,
    this.isLoadingOlder = false,
    this.hasMoreOlder = true,
    this.typingUserIds = const [],
    this.isOffline = false,
    this.error,
  });

  /// Newest-first, matching Firestore's `orderBy(sentAt, descending: true)`
  /// — the chat screen renders this directly into a reversed `ListView`.
  final List<Message> messages;
  final bool isLoading;
  final bool isLoadingOlder;
  final bool hasMoreOlder;
  final List<String> typingUserIds;
  final bool isOffline;
  final Failure? error;

  ChatState copyWith({
    List<Message>? messages,
    bool? isLoading,
    bool? isLoadingOlder,
    bool? hasMoreOlder,
    List<String>? typingUserIds,
    bool? isOffline,
    Failure? error,
    bool clearError = false,
  }) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
      hasMoreOlder: hasMoreOlder ?? this.hasMoreOlder,
      typingUserIds: typingUserIds ?? this.typingUserIds,
      isOffline: isOffline ?? this.isOffline,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    messages,
    isLoading,
    isLoadingOlder,
    hasMoreOlder,
    typingUserIds,
    isOffline,
    error,
  ];
}
