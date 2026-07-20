import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../presence/domain/presence_repository.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../bloc/chat_cubit.dart';
import '../bloc/chat_state.dart';
import '../widgets/chat_composer.dart';
import '../widgets/message_bubble.dart';
import '../widgets/presence_dot.dart';
import '../widgets/typing_indicator.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({
    required this.conversationId,
    required this.currentUserId,
    required this.otherUserId,
    required this.otherUserName,
    super.key,
  });

  final String conversationId;
  final String currentUserId;
  final String otherUserId;
  final String otherUserName;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ChatCubit(
        conversationId: conversationId,
        currentUserId: currentUserId,
        chatRepository: getIt<ChatRepository>(),
      ),
      child: _ChatView(
        currentUserId: currentUserId,
        otherUserId: otherUserId,
        otherUserName: otherUserName,
      ),
    );
  }
}

class _ChatView extends StatefulWidget {
  const _ChatView({
    required this.currentUserId,
    required this.otherUserId,
    required this.otherUserName,
  });

  final String currentUserId;
  final String otherUserId;
  final String otherUserName;

  @override
  State<_ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<_ChatView> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    // The list is reversed (newest at the bottom), so "load more history"
    // triggers near the top of the scroll extent, not the bottom.
    if (_scrollController.position.pixels >
        _scrollController.position.maxScrollExtent - 200) {
      unawaited(context.read<ChatCubit>().loadOlderMessages());
    }
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked != null && mounted) {
      await context.read<ChatCubit>().sendImage(File(picked.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                CircleAvatar(child: Text(widget.otherUserName[0].toUpperCase())),
                PresenceDot(
                  userId: widget.otherUserId,
                  presenceRepository: getIt<PresenceRepository>(),
                ),
              ],
            ),
            const SizedBox(width: 12),
            Text(widget.otherUserName),
          ],
        ),
      ),
      body: BlocBuilder<ChatCubit, ChatState>(
        builder: (context, state) {
          return Column(
            children: [
              if (state.isOffline)
                const InlineBanner(
                  message: "You're offline — messages will send once reconnected.",
                  icon: Icons.wifi_off,
                ),
              Expanded(
                child: state.isLoading
                    ? const LoadingView()
                    : state.messages.isEmpty
                    ? const EmptyStateView(
                        icon: Icons.chat_bubble_outline,
                        title: 'Say hello',
                        message: 'No messages yet — send the first one.',
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount:
                            state.messages.length + (state.isLoadingOlder ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == state.messages.length) {
                            return const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            );
                          }
                          final message = state.messages[index];
                          final isMine = message.senderId == widget.currentUserId;
                          return MessageBubble(
                            message: message,
                            isMine: isMine,
                            isReadByOther: message.readBy.contains(
                              widget.otherUserId,
                            ),
                            onRetry: message.status == MessageStatus.failed
                                ? () => context.read<ChatCubit>().retry(message)
                                : null,
                          );
                        },
                      ),
              ),
              if (state.typingUserIds.isOtherUserTyping(widget.currentUserId))
                TypingIndicator(name: widget.otherUserName),
              ChatComposer(
                onSend: (text) => context.read<ChatCubit>().sendText(text),
                onChanged: (text) => context.read<ChatCubit>().onComposerChanged(text),
                onPickImage: _pickImage,
              ),
            ],
          );
        },
      ),
    );
  }
}

extension on List<String> {
  bool isOtherUserTyping(String currentUserId) => any((id) => id != currentUserId);
}
