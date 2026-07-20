import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../presence/domain/presence_repository.dart';
import '../../domain/entities/chat_user.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/repositories/chat_repository.dart';
import '../bloc/conversations_cubit.dart';
import '../widgets/presence_dot.dart';
import 'chat_screen.dart';
import 'new_conversation_screen.dart';

class ConversationsListScreen extends StatelessWidget {
  const ConversationsListScreen({required this.currentUserId, super.key});

  final String currentUserId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ConversationsCubit(
        userId: currentUserId,
        chatRepository: getIt<ChatRepository>(),
      ),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Chats'),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () =>
                  context.read<AuthBloc>().add(const SignOutRequested()),
            ),
          ],
        ),
        body: BlocBuilder<ConversationsCubit, ConversationsState>(
          builder: (context, state) {
            if (state.isLoading) return const LoadingView();
            if (state.conversations.isEmpty) {
              return const EmptyStateView(
                icon: Icons.chat_bubble_outline,
                title: 'No conversations yet',
                message: 'Tap the + button to message someone.',
              );
            }
            return ListView.separated(
              itemCount: state.conversations.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
              itemBuilder: (context, index) => _ConversationTile(
                conversation: state.conversations[index],
                currentUserId: currentUserId,
              ),
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => NewConversationScreen(currentUserId: currentUserId),
            ),
          ),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation, required this.currentUserId});

  final Conversation conversation;
  final String currentUserId;

  @override
  Widget build(BuildContext context) {
    final otherUserId = conversation.otherParticipant(currentUserId);
    return FutureBuilder<ChatUser?>(
      future: getIt<ChatRepository>()
          .getUser(otherUserId)
          .then((either) => either.match((_) => null, (user) => user)),
      builder: (context, snapshot) {
        final user = snapshot.data;
        final name = user?.displayName ?? '...';
        return ListTile(
          leading: Stack(
            alignment: Alignment.bottomRight,
            children: [
              CircleAvatar(
                backgroundImage: user?.photoUrl != null
                    ? NetworkImage(user!.photoUrl!)
                    : null,
                child: user?.photoUrl == null
                    ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?')
                    : null,
              ),
              PresenceDot(
                userId: otherUserId,
                presenceRepository: getIt<PresenceRepository>(),
              ),
            ],
          ),
          title: Text(name),
          subtitle: Text(
            conversation.lastMessageText ?? 'Say hello',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: conversation.lastMessageAt != null
              ? Text(
                  DateFormat.Hm().format(conversation.lastMessageAt!),
                  style: Theme.of(context).textTheme.labelSmall,
                )
              : null,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChatScreen(
                conversationId: conversation.id,
                currentUserId: currentUserId,
                otherUserId: otherUserId,
                otherUserName: name,
              ),
            ),
          ),
        );
      },
    );
  }
}
