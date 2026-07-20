import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/conversation.dart';
import '../../domain/repositories/chat_repository.dart';

class ConversationsState {
  const ConversationsState({this.conversations = const [], this.isLoading = true});

  final List<Conversation> conversations;
  final bool isLoading;

  ConversationsState copyWith({List<Conversation>? conversations, bool? isLoading}) {
    return ConversationsState(
      conversations: conversations ?? this.conversations,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class ConversationsCubit extends Cubit<ConversationsState> {
  ConversationsCubit({required String userId, required ChatRepository chatRepository})
    : super(const ConversationsState()) {
    _subscription = chatRepository
        .watchConversations(userId)
        .listen(
          (conversations) =>
              emit(state.copyWith(conversations: conversations, isLoading: false)),
          onError: (_) => emit(state.copyWith(isLoading: false)),
        );
  }

  StreamSubscription<List<Conversation>>? _subscription;

  @override
  Future<void> close() {
    unawaited(_subscription?.cancel());
    return super.close();
  }
}
