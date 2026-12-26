import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/models/user.dart';
import 'package:talents_local/screens/chat_screen.dart';
import 'package:talents_local/screens/conversations_screen.dart';
import 'package:talents_local/screens/home_screen.dart';
import 'package:talents_local/services/chat_service.dart';

import 'helpers.dart';

class FailingChatService extends ChatService {
  FailingChatService({super.auth, super.firestore});

  @override
  Future<void> sendMessage(String receiverId, String text) async =>
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
}

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore db;
  late ChatService service;
  final ben = UserModel(uid: 'ben', username: 'Ben');

  setUp(() {
    auth = signedInAs('awa');
    db = FakeFirebaseFirestore();
    service = ChatService(auth: auth, firestore: db);
  });

  Future<int> messageCount() async => (await db
          .collection('chat_rooms')
          .doc('awa_ben')
          .collection('messages')
          .get())
      .docs
      .length;

  test('même conversation dans les deux sens', () {
    expect(chatRoomId('b', 'a'), 'a_b');
    expect(chatRoomId('a', 'b'), 'a_b');
  });

  test('un message met à jour la conversation', () async {
    await service.sendMessage('ben', ' Bonjour ');
    final room = db.collection('chat_rooms').doc('awa_ben');
    final data = (await room.get()).data()!;
    expect(data.keys.toSet(), {'participants', 'lastMessage', 'updatedAt'});
    expect(data['participants'], ['awa', 'ben']);
    expect(data['lastMessage'], 'Bonjour');
    final message =
        (await room.collection('messages').get()).docs.single.data();
    expect(
        message.keys.toSet(), {'senderId', 'receiverId', 'text', 'timestamp'});
    expect(message['senderId'], 'awa');
    expect(message['receiverId'], 'ben');
    expect(message['text'], 'Bonjour');
  });

  test('un message vide n\'est pas envoyé', () async {
    await service.sendMessage('ben', '   ');
    expect((await db.collection('chat_rooms').get()).docs, isEmpty);
  });

  testWidgets('double appui : un seul message', (tester) async {
    await pumpScreen(tester, ChatScreen(receiver: ben), auth: auth, db: db);
    await tester.enterText(find.byType(TextField), 'Bonjour');
    await tester.tap(find.byIcon(Icons.send));
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(await messageCount(), 1);
    expect(find.text('Bonjour'), findsOneWidget);
  });

  testWidgets('s\'ouvre sur les derniers messages', (tester) async {
    for (var i = 0; i < 40; i++) {
      await db
          .collection('chat_rooms')
          .doc('awa_ben')
          .collection('messages')
          .add({
        'senderId': 'ben',
        'receiverId': 'awa',
        'text': 'message $i',
        'timestamp': Timestamp.fromDate(DateTime(2026, 1, 1, 10, i)),
      });
    }
    await pumpScreen(tester, ChatScreen(receiver: ben), auth: auth, db: db);
    expect(find.text('message 39'), findsOneWidget);
    expect(find.text('message 0'), findsNothing);
  });

  testWidgets('un échec rend le texte', (tester) async {
    await pumpScreen(tester, ChatScreen(receiver: ben),
        auth: auth,
        db: db,
        chatService: FailingChatService(auth: auth, firestore: db));
    await tester.enterText(find.byType(TextField), 'Bonjour');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();
    await tester.pump();
    expect(find.text('Message non envoyé.'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Bonjour'), findsOneWidget);
  });

  testWidgets('liste des conversations', (tester) async {
    await db.collection('users').doc('ben').set(ben.toMap());
    Future<void> room(String other, String text, int day) =>
        db.collection('chat_rooms').doc('awa_$other').set({
          'participants': ['awa', other],
          'lastMessage': text,
          'updatedAt': Timestamp.fromDate(DateTime(2026, 1, day)),
        });
    await room('ben', 'ancien', 1);
    await room('chloe', 'recent', 2);
    await pumpScreen(tester, const HomeScreen(), auth: auth, db: db);
    await tester.tap(find.byIcon(Icons.chat));
    await tester.pumpAndSettle();
    expect(find.text('Utilisateur'), findsOneWidget);
    expect(tester.getTopLeft(find.text('recent')).dy,
        lessThan(tester.getTopLeft(find.text('ancien')).dy));
    await tester.tap(find.text('Ben'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('liste vide', (tester) async {
    await pumpScreen(tester, const ConversationsScreen(), auth: auth, db: db);
    expect(find.text('Aucune conversation pour le moment'), findsOneWidget);
  });
}
