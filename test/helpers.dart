import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/chat_service.dart';
import 'package:talents_local/services/talent_service.dart';

MockFirebaseAuth signedInAs(String uid) =>
    MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: uid));

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  required MockFirebaseAuth auth,
  required FakeFirebaseFirestore db,
  AuthService? authService,
  TalentService? talentService,
  ChatService? chatService,
}) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthService>(
          create: (_) => authService ?? AuthService(auth: auth, firestore: db),
        ),
        Provider<TalentService>(
          create: (_) =>
              talentService ?? TalentService(auth: auth, firestore: db),
        ),
        Provider<ChatService>(
          create: (_) => chatService ?? ChatService(auth: auth, firestore: db),
        ),
      ],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

void useSmallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 300);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
