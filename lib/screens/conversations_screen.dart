import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/models/conversation.dart';
import 'package:talents_local/models/user.dart';
import 'package:talents_local/screens/chat_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/chat_service.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  late final Stream<List<Conversation>> _conversations;
  final Map<String, Future<UserModel>> _users = {};

  @override
  void initState() {
    super.initState();
    _conversations = context.read<ChatService>().getConversations();
  }

  Future<UserModel> _user(String uid) => _users[uid] ??= context
      .read<AuthService>()
      .getUser(uid)
      .catchError((_) => UserModel(uid: uid, username: 'Utilisateur'));

  String _formatDate(DateTime date) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Conversations')),
      body: StreamBuilder<List<Conversation>>(
        stream: _conversations,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Impossible de charger les conversations.'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final conversations = snapshot.data!;
          if (conversations.isEmpty) {
            return const Center(
              child: Text('Aucune conversation pour le moment'),
            );
          }
          return ListView.builder(
            itemCount: conversations.length,
            itemBuilder: (context, index) {
              final conversation = conversations[index];
              return FutureBuilder<UserModel>(
                future: _user(conversation.otherUserId),
                builder: (context, snapshot) {
                  final user = snapshot.data;
                  return ListTile(
                    title: Text(user?.username ?? '…'),
                    subtitle: Text(
                      conversation.lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(_formatDate(conversation.updatedAt)),
                    onTap: user == null
                        ? null
                        : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(receiver: user),
                              ),
                            ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
