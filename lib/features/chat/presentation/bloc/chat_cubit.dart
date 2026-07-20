import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/message.dart';
import '../../domain/repositories/chat_repository.dart';
import 'chat_state.dart';

/// One `ChatCubit` per open conversation screen.
///
/// Owns three things that need to agree on a single `messages` list:
/// the live Firestore window (reactive, newest N messages), older pages
/// loaded on demand (static once fetched), and messages sent by this user
/// that haven't round-tripped through Firestore yet (optimistic, shown
/// immediately with [MessageStatus.sending]).
class ChatCubit extends Cubit<ChatState> {
  ChatCubit({
    required String conversationId,
    required String currentUserId,
    required ChatRepository chatRepository,
    Connectivity? connectivity,
  }) : _conversationId = conversationId,
       _currentUserId = currentUserId,
       _chatRepository = chatRepository,
       _connectivity = connectivity ?? Connectivity(),
       super(const ChatState()) {
    _subscribeToMessages();
    _subscribeToConnectivity();
    unawaited(
      _chatRepository.markConversationRead(
        conversationId: conversationId,
        userId: currentUserId,
      ),
    );
  }

  final String _conversationId;
  final String _currentUserId;
  final ChatRepository _chatRepository;
  final Connectivity _connectivity;

  StreamSubscription<List<Message>>? _messagesSubscription;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _typingDebounce;
  bool _isTyping = false;

  /// Older pages already fetched via [loadOlderMessages] — merged with the
  /// live window on every emission rather than re-fetched.
  final List<Message> _olderMessages = [];

  /// Sent-by-me messages not yet confirmed in the live Firestore window,
  /// keyed by the client-generated id so a confirmed arrival can replace
  /// the optimistic entry with the same key.
  final Map<String, Message> _pendingMessages = {};

  List<Message> _liveWindow = const [];

  void _subscribeToMessages() {
    _messagesSubscription = _chatRepository
        .watchMessages(_conversationId)
        .listen(
          (messages) {
            _liveWindow = messages;
            for (final message in messages) {
              _pendingMessages.remove(message.id);
            }
            _emitMerged();
          },
          onError: (_) => emit(state.copyWith(isLoading: false)),
        );
  }

  void _subscribeToConnectivity() {
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((
      results,
    ) {
      emit(state.copyWith(isOffline: results.contains(ConnectivityResult.none)));
    });
  }

  void _emitMerged() {
    final combined = <String, Message>{};
    for (final message in _olderMessages) {
      combined[message.id] = message;
    }
    for (final message in _liveWindow) {
      combined[message.id] = message;
    }
    for (final message in _pendingMessages.values) {
      combined[message.id] = message;
    }
    final sorted = combined.values.toList()
      ..sort((a, b) => b.sentAt.compareTo(a.sentAt));
    emit(state.copyWith(messages: sorted, isLoading: false));
  }

  Future<void> sendText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _sendMessage(text: trimmed);
    await setTyping(isTyping: false);
  }

  Future<void> sendImage(File file) async {
    final uploadResult = await _chatRepository.uploadImage(
      conversationId: _conversationId,
      file: file,
    );
    await uploadResult.match(
      (failure) async => emit(state.copyWith(error: failure)),
      (url) => _sendMessage(imageUrl: url),
    );
  }

  Future<void> _sendMessage({String? text, String? imageUrl}) async {
    final id = const Uuid().v4();
    final optimistic = Message(
      id: id,
      conversationId: _conversationId,
      senderId: _currentUserId,
      sentAt: DateTime.now(),
      status: MessageStatus.sending,
      text: text,
      imageUrl: imageUrl,
    );
    _pendingMessages[id] = optimistic;
    _emitMerged();

    final result = await _chatRepository.sendMessage(
      messageId: id,
      conversationId: _conversationId,
      senderId: _currentUserId,
      text: text,
      imageUrl: imageUrl,
    );

    if (isClosed) return;
    result.match(
      (failure) {
        _pendingMessages[id] = optimistic.copyWith(status: MessageStatus.failed);
        _emitMerged();
      },
      (_) {
        // Left as MessageStatus.sending in the pending map — the live
        // Firestore listener will report this same id back with
        // MessageStatus.sent shortly and _subscribeToMessages removes it
        // from _pendingMessages at that point.
      },
    );
  }

  Future<void> retry(Message message) async {
    _pendingMessages[message.id] = message.copyWith(status: MessageStatus.sending);
    _emitMerged();
    final result = await _chatRepository.retryMessage(message);
    if (isClosed) return;
    result.match(
      (failure) {
        _pendingMessages[message.id] =
            message.copyWith(status: MessageStatus.failed);
        _emitMerged();
      },
      (_) {},
    );
  }

  Future<void> loadOlderMessages() async {
    if (state.isLoadingOlder || !state.hasMoreOlder || state.messages.isEmpty) {
      return;
    }
    emit(state.copyWith(isLoadingOlder: true));
    final oldest = state.messages.last.sentAt;
    final result = await _chatRepository.fetchOlderMessages(
      conversationId: _conversationId,
      before: oldest,
    );
    if (isClosed) return;
    result.match(
      (failure) => emit(state.copyWith(isLoadingOlder: false, error: failure)),
      (older) {
        _olderMessages.addAll(older);
        emit(state.copyWith(hasMoreOlder: older.length >= 30));
        _emitMerged();
        emit(state.copyWith(isLoadingOlder: false));
      },
    );
  }

  /// Called on every keystroke in the composer; debounced so it doesn't
  /// write to Firestore on every character.
  Future<void> onComposerChanged(String text) async {
    _typingDebounce?.cancel();
    if (text.isNotEmpty && !_isTyping) {
      await setTyping(isTyping: true);
    }
    _typingDebounce = Timer(
      const Duration(seconds: 3),
      () => unawaited(setTyping(isTyping: false)),
    );
  }

  Future<void> setTyping({required bool isTyping}) async {
    if (_isTyping == isTyping) return;
    _isTyping = isTyping;
    await _chatRepository.setTyping(
      conversationId: _conversationId,
      userId: _currentUserId,
      isTyping: isTyping,
    );
  }

  @override
  Future<void> close() {
    unawaited(_messagesSubscription?.cancel());
    unawaited(_connectivitySubscription?.cancel());
    _typingDebounce?.cancel();
    if (_isTyping) unawaited(setTyping(isTyping: false));
    return super.close();
  }
}
