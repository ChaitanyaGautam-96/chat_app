import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/chat_user.dart';
import '../../domain/repositories/chat_repository.dart';
import 'chat_screen.dart';

class NewConversationScreen extends StatefulWidget {
  const NewConversationScreen({required this.currentUserId, super.key});

  final String currentUserId;

  @override
  State<NewConversationScreen> createState() => _NewConversationScreenState();
}

class _NewConversationScreenState extends State<NewConversationScreen> {
  final _controller = TextEditingController();
  List<ChatUser> _results = const [];
  bool _isLoading = false;
  bool _isStartingChat = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    setState(() => _isLoading = true);
    final result = await getIt<ChatRepository>().searchUsers(
      query: query,
      excludeUserId: widget.currentUserId,
    );
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _results = result.match((_) => const [], (users) => users);
    });
  }

  Future<void> _startChat(ChatUser user) async {
    setState(() => _isStartingChat = true);
    final result = await getIt<ChatRepository>().createOrGetConversation(
      currentUserId: widget.currentUserId,
      otherUserId: user.uid,
    );
    if (!mounted) return;
    setState(() => _isStartingChat = false);
    result.match(
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      ),
      (conversationId) => Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(
            conversationId: conversationId,
            currentUserId: widget.currentUserId,
            otherUserId: user.uid,
            otherUserName: user.displayName,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search by name...',
            border: InputBorder.none,
          ),
          onChanged: _search,
        ),
      ),
      body: Stack(
        children: [
          if (_isLoading)
            const LoadingView()
          else if (_controller.text.isEmpty)
            const EmptyStateView(
              icon: Icons.search,
              title: 'Find someone to chat with',
              message: 'Search by their display name.',
            )
          else if (_results.isEmpty)
            const EmptyStateView(
              icon: Icons.person_search,
              title: 'No matches',
              message: 'Try a different name.',
            )
          else
            ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, index) {
                final user = _results[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: user.photoUrl != null
                        ? NetworkImage(user.photoUrl!)
                        : null,
                    child: user.photoUrl == null
                        ? Text(user.displayName[0].toUpperCase())
                        : null,
                  ),
                  title: Text(user.displayName),
                  onTap: _isStartingChat ? null : () => _startChat(user),
                );
              },
            ),
          if (_isStartingChat)
            const ColoredBox(
              color: Colors.black26,
              child: LoadingView(),
            ),
        ],
      ),
    );
  }
}
