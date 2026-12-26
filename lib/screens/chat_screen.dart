import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/models/message.dart';
import 'package:talents_local/models/user.dart';
import 'package:talents_local/services/chat_service.dart';
import 'package:talents_local/widgets/chat_bubble.dart';
import 'package:talents_local/widgets/chat_input.dart';

class ChatScreen extends StatefulWidget {
  final UserModel receiver;

  const ChatScreen({super.key, required this.receiver});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  late final Stream<List<Message>> _messages;

  @override
  void initState() {
    super.initState();
    _messages = context.read<ChatService>().getMessages(widget.receiver.uid);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text;
    // Vidé avant l'envoi : un double appui n'envoie qu'un message.
    _messageController.clear();
    try {
      await context.read<ChatService>().sendMessage(widget.receiver.uid, text);
    } catch (_) {
      if (!mounted) return;
      if (_messageController.text.isEmpty) _messageController.text = text;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Message non envoyé.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.receiver.username)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<Message>>(
                stream: _messages,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(child: Text('Une erreur est survenue'));
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final messages = snapshot.data!;
                  return ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: messages.length,
                    itemBuilder: (context, index) => ChatBubble(
                      message: messages[index],
                      isMe: messages[index].senderId != widget.receiver.uid,
                    ),
                  );
                },
              ),
            ),
            ChatInput(controller: _messageController, onSend: _sendMessage),
          ],
        ),
      ),
    );
  }
}
