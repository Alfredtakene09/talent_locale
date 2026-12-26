# Premier parcours utilisable : plan de réalisation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Se connecter, publier une annonce, voir son détail, contacter l'auteur et recevoir une réponse, sur Android.

**Architecture:** On complète l'existant : modèles, services Firebase fournis par `provider`, écrans Material. Les services reçoivent leurs instances Firebase en paramètre optionnel, ce qui permet de les tester avec des simulateurs. `firestore.rules` porte la sécurité, testée sur l'émulateur.

**Tech Stack:** Flutter 3.47.9, `firebase_core ^5.3.0`, `firebase_auth ^7.2.0`, `cloud_firestore ^7.3.0`, `provider ^6.0.0`. Tests : `fake_cloud_firestore ^4.5.0`, `firebase_auth_mocks ^0.16.0`, `firebase-tools 16.0.1`, `@firebase/rules-unit-testing 6.0.0`.

**Spec:** `docs/superpowers/specs/2026-12-26-premier-parcours-design.md`

## Global Constraints

- Identifiant Android (`applicationId` et `namespace`) : `com.monodebe.talentslocal`.
- Android seulement ; ne pas modifier `ios/`, `macos/`, `linux/`, `windows/`, `web/`.
- Textes de l'interface en français, style Material actuel.
- Titre 3-80 caractères, description 10-2000, ville 2-80, message 1-2000, tous après `trim()`. Nom affiché 2-50 (choix du plan, absent de la conception).
- Une seule catégorie par annonce ; « Tous » n'est pas publiable.
- L'e-mail n'est jamais écrit dans Firestore. Toutes les dates écrites sont `FieldValue.serverTimestamp()`.
- Hors lot : photos, avis, modification d'annonce, notifications, carte, favoris.
- Chaque tâche se termine avec `flutter analyze` et `flutter test` sans erreur.

## Review Focus

1. **Hors ligne** : une écriture Firestore simple attend indéfiniment le réseau. Publier doit échouer avec un message, pas tourner sans fin ni publier en double plus tard. (Tâche 4)
2. **Double appui** sur « Publier » ou « Envoyer » : une seule annonce, un seul message. (Tâches 4 et 6)
3. **Champs remplis d'espaces** : refusés, rien n'est écrit. (Tâches 4 et 6)
4. **Profil de l'auteur absent** : afficher « Utilisateur », sans planter. (Tâches 3, 5 et 6)
5. **Petit écran avec clavier ouvert** : les formulaires défilent, sans débordement. (Tâches 3 et 4)

## Fichiers

| Fichier | Rôle |
|---|---|
| `lib/models/user.dart`, `talent.dart`, `message.dart` | modèles réduits aux champs de la conception |
| `lib/models/conversation.dart` (nouveau) | une ligne de la liste des conversations |
| `lib/services/auth_service.dart` (nouveau) | comptes et fiches `users` |
| `lib/services/talent_service.dart`, `chat_service.dart` | annonces ; messages et conversations |
| `lib/screens/auth_screen.dart`, `create_talent_screen.dart`, `talent_detail_screen.dart`, `conversations_screen.dart` (nouveaux) | un écran chacun |
| `lib/screens/home_screen.dart`, `chat_screen.dart`, `lib/widgets/talent_card.dart` | écrans existants à brancher |
| `firestore.rules`, `firebase.json`, `firestore-tests/` (nouveaux) | sécurité et ses tests |

---

### Task 1: Socle : Git, dépendances et build Android

**Files:**
- Create: `.gitignore`, `android/settings.gradle.kts`, `android/build.gradle.kts`, `android/app/build.gradle.kts`, `android/app/src/main/kotlin/com/monodebe/talentslocal/MainActivity.kt`
- Modify: `pubspec.yaml`, `android/gradle.properties`, `android/gradle/wrapper/gradle-wrapper.properties`
- Delete: les trois `build.gradle`/`settings.gradle` Groovy, l'ancien `MainActivity.kt`, `lib/home_page.dart`, `lib/add_talent.dart`, `lib/search_talent.dart`, `test/widget_test.dart`

- [ ] **Step 1: Créer le dépôt.** Ajouter le `.gitignore` racine du modèle Flutter (il exclut `.dart_tool/`, `build/`, `.flutter-plugins*`). `git init -b main`, vérifier avec `git status --short` que ni `.dart_tool` ni `android/local.properties` n'apparaissent, puis commit `chore: état initial`. Créer la branche `premier-parcours`.
- [ ] **Step 2: Dépendances.** Retirer `firebase_storage`, `image_picker`, `cached_network_image`, `geolocator`, `google_maps_flutter`, `intl`, `url_launcher`, `share_plus` et la section `assets:`. Mettre les autres aux versions du Tech Stack, `cupertino_icons ^2.0.0` et `flutter_lints ^6.0.0`. Ajouter les deux paquets de test Dart en dev.
- [ ] **Step 3: Android.** Générer dans un dossier temporaire un projet de référence : `flutter create --platforms=android --org com.monodebe talents_local`. Reprendre ses trois fichiers `.kts`, son `gradle.properties` et son URL de wrapper (Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0, Java 17). Remplacer `com.monodebe.talents_local` par `com.monodebe.talentslocal`, aussi dans le `package` de `MainActivity.kt`.
- [ ] **Step 4: Supprimer** les fichiers listés ci-dessus.
- [ ] **Step 5: Vérifier.** `flutter pub get`, puis `flutter analyze` : aucune erreur (les avertissements de `home_screen.dart` et `talent_service.dart` disparaissent en tâches 2 et 5). `flutter build apk --debug` : `Built build\app\outputs\flutter-apk\app-debug.apk`.
  Si le build réclame les licences Android, s'arrêter : c'est au porteur du projet de les accepter.
- [ ] **Step 6: Commit** `chore: mise à niveau Android et Firebase`

### Task 2: Modèles et filtres

**Files:**
- Create: `lib/models/conversation.dart`, `test/models_test.dart`
- Modify: `lib/models/user.dart`, `lib/models/talent.dart`, `lib/models/message.dart`, `lib/services/talent_service.dart`, `lib/widgets/talent_card.dart`

**Interfaces — Produces:**
- `UserModel({required String uid, required String username})`, avec `toMap()` et `fromMap(Map<String, dynamic>)`
- `Talent({required String id, userId, title, description, List<String> categories, String location, DateTime createdAt, bool isAvailable = true})`, avec `fromMap` ; `toMap()` supprimé (l'écriture est dans `createTalent`)
- `const List<String> talentCategories` dans `talent.dart` : Musique, Artisanat, Cuisine, Danse, Photographie, Design, Autre
- `List<Talent> filterTalents(List<Talent> talents, {String category = 'Tous', String city = ''})` dans `talent.dart`
- `Message.fromMap` ; `toMap()` supprimé
- `Conversation({required String otherUserId, required String lastMessage, required DateTime updatedAt})`, avec `factory Conversation.fromMap(Map<String, dynamic> map, String currentUserId)`

- [ ] **Step 1: Tests qui échouent**

```dart
Talent talent(String category, String city) => Talent(
    id: city, userId: 'a', title: 'T', description: 'D',
    categories: [category], location: city, createdAt: DateTime(2026));
final all = [talent('Musique', 'Cotonou'), talent('Danse', 'Porto-Novo')];

test('filtre catégorie et ville', () {
  expect(filterTalents(all), all);
  expect(filterTalents(all, category: 'Danse').single.id, 'Porto-Novo');
  expect(filterTalents(all, city: ' coto ').single.id, 'Cotonou');
  expect(filterTalents(all, category: 'Danse', city: 'coto'), isEmpty);
});

test('une date serveur en attente vaut maintenant', () {
  final before = DateTime.now();
  final dates = [
    Message.fromMap({'text': 'x', 'timestamp': null}).timestamp,
    Talent.fromMap({'createdAt': null}).createdAt,
    Conversation.fromMap({'participants': ['a', 'b'], 'updatedAt': null}, 'a').updatedAt,
  ];
  for (final d in dates) {
    expect(d.isBefore(before), isFalse);
  }
});

test('conversation : trouve l\'interlocuteur', () {
  final c = Conversation.fromMap({'participants': ['a', 'b'], 'lastMessage': 'Salut'}, 'b');
  expect(c.otherUserId, 'a');
});
```

- [ ] **Step 2:** `flutter test test/models_test.dart` : échec de compilation, `filterTalents` et `Conversation` inconnus.
- [ ] **Step 3: Implémenter** les signatures ci-dessus. Dates : `(map[...] as Timestamp?)?.toDate() ?? DateTime.now()`. Dans `TalentService`, supprimer `addRating`, `updateTalent`, `createTalent` (recréé en tâche 4), `getTalentsByCategory` (la branche correspondante de `home_screen.dart` appelle `getAllTalents()` en attendant la tâche 5) et `getTalentsByLocation`. Retirer note et image de `TalentCard`.
- [ ] **Step 4:** `flutter test` et `flutter analyze` : succès.
- [ ] **Step 5: Commit** `refactor: modèles réduits et filtres en mémoire`

### Task 3: Comptes

**Files:**
- Create: `lib/services/auth_service.dart`, `lib/screens/auth_screen.dart`, `test/helpers.dart`, `test/auth_test.dart`
- Modify: `lib/main.dart`, `lib/services/talent_service.dart`, `lib/services/chat_service.dart`

**Interfaces — Produces:**
- `AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})` : `User? get currentUser`, `Stream<User?> get authStateChanges`, `Future<void> signUp({required String email, required String password, required String username})`, `Future<void> signIn(String email, String password)`, `Future<void> sendPasswordReset(String email)`, `Future<void> signOut()`, `Future<UserModel> getUser(String uid)`
- `TalentService` et `ChatService` : même constructeur optionnel `({FirebaseAuth? auth, FirebaseFirestore? firestore})`
- `String authErrorMessage(FirebaseAuthException e)` dans `auth_service.dart`
- `Future<bool> requireSignIn(BuildContext context)` dans `auth_screen.dart` : `true` immédiatement si connecté, sinon ouvre `AuthScreen` et renvoie `true` seulement après connexion
- `MyApp({AuthService? authService, TalentService? talentService, ChatService? chatService})`, qui fournit les trois par `Provider`
- `test/helpers.dart` : `Future<void> pumpScreen(WidgetTester tester, Widget screen, {required MockFirebaseAuth auth, required FakeFirebaseFirestore db})`, qui entoure l'écran des trois services et d'un `MaterialApp`

- [ ] **Step 1: Tests qui échouent**

```dart
test('inscription : fiche publique sans e-mail', () async {
  await service.signUp(email: 'awa@example.com', password: 'secret1', username: ' Awa ');
  final uid = auth.currentUser!.uid;
  final doc = await db.collection('users').doc(uid).get();
  expect(doc.data(), {'uid': uid, 'username': 'Awa'});
});

test('profil absent : nom de repli', () async {
  expect((await service.getUser('inconnu')).username, 'Utilisateur');
});

test('erreurs en français', () {
  String msg(String code) => authErrorMessage(FirebaseAuthException(code: code));
  expect(msg('invalid-credential'), 'E-mail ou mot de passe incorrect.');
  expect(msg('email-already-in-use'), 'Un compte existe déjà avec cet e-mail.');
  expect(msg('weak-password'), 'Mot de passe trop court (6 caractères minimum).');
  expect(msg('invalid-email'), 'Adresse e-mail invalide.');
  expect(msg('network-request-failed'), 'Pas de connexion Internet.');
  expect(msg('autre'), 'Une erreur est survenue. Réessayez.');
});

testWidgets('formulaire utilisable sur petit écran', (tester) async {
  tester.view.physicalSize = const Size(320, 300);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpScreen(tester, const AuthScreen(), auth: auth, db: db);
  await tester.tap(find.text('Créer un compte'));
  await tester.pumpAndSettle();
  expect(find.text('Nom affiché'), findsOneWidget);
  expect(tester.takeException(), isNull);
});
```

- [ ] **Step 2:** `flutter test test/auth_test.dart` : échec, `AuthService` inconnu.
- [ ] **Step 3: `AuthService`.** Si l'écriture de la fiche échoue pendant `signUp`, supprimer le compte qui vient d'être créé puis relancer l'erreur : sinon l'e-mail resterait pris par un compte sans nom.
- [ ] **Step 4: `AuthScreen`.** Un `Form` défilant : e-mail, mot de passe, et « Nom affiché » en mode inscription. Boutons « Se connecter » / « Créer mon compte », lien « Créer un compte » / « J'ai déjà un compte », lien « Mot de passe oublié ? ». Après envoi du lien, toujours afficher « Si un compte existe, un e-mail a été envoyé. » Bouton désactivé pendant l'envoi ; erreurs en `SnackBar` ; succès : `Navigator.pop(context, true)`.
- [ ] **Step 5:** `flutter test` : succès. **Commit** `feat: comptes par e-mail`

### Task 4: Publier une annonce

**Files:**
- Create: `lib/screens/create_talent_screen.dart`, `test/create_talent_test.dart`
- Modify: `lib/services/talent_service.dart`

**Interfaces:**
- Consumes: `talentCategories`, `pumpScreen`
- Produces: `Future<void> TalentService.createTalent({required String title, required String description, required String category, required String location})`, `Future<void> TalentService.deleteTalent(String talentId)`, `const CreateTalentScreen()`

- [ ] **Step 1: Tests qui échouent** (l'utilisateur simulé, `uid: 'awa'`, est connecté)

```dart
Future<void> fill(WidgetTester tester, {String title = 'Cours de guitare'}) async {
  await tester.enterText(find.widgetWithText(TextFormField, 'Titre'), title);
  await tester.enterText(find.widgetWithText(TextFormField, 'Description'), 'Tous niveaux, à domicile.');
  await tester.enterText(find.widgetWithText(TextFormField, 'Ville'), ' Cotonou ');
  await tester.tap(find.text('Catégorie'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Musique').last);
  await tester.pumpAndSettle();
}

testWidgets('un double appui publie une seule annonce', (tester) async {
  await pumpScreen(tester, const CreateTalentScreen(), auth: auth, db: db);
  await fill(tester);
  await tester.tap(find.text('Publier'));
  await tester.tap(find.text('Publier'), warnIfMissed: false);
  await tester.pumpAndSettle();
  final data = (await db.collection('talents').get()).docs.single.data();
  expect(data.keys.toSet(), {'userId', 'title', 'description', 'categories',
      'location', 'createdAt', 'isAvailable'});
  expect(data['userId'], 'awa');
  expect(data['categories'], ['Musique']);
  expect(data['location'], 'Cotonou');
});

testWidgets('un titre d\'espaces est refusé', (tester) async {
  await pumpScreen(tester, const CreateTalentScreen(), auth: auth, db: db);
  await fill(tester, title: '     ');
  await tester.tap(find.text('Publier'));
  await tester.pumpAndSettle();
  expect(find.text('Entre 3 et 80 caractères'), findsOneWidget);
  expect((await db.collection('talents').get()).docs, isEmpty);
});
```

Ajouter deux tests :
- `'un échec conserve la saisie'` : avec un `TalentService` de test dont `createTalent` lève une `FirebaseException`, on voit « Publication impossible. Vérifiez votre connexion. », le titre est toujours là et « Publier » est de nouveau actif.
- `'petit écran'` : même vérification 320x300 qu'en tâche 3.

- [ ] **Step 2:** `flutter test test/create_talent_test.dart` : échec, écran inconnu.
- [ ] **Step 3: Implémenter.** `createTalent` et `deleteTalent` passent par `runTransaction` : contrairement à `add()` et `delete()`, une transaction échoue hors ligne au lieu d'attendre puis d'écrire plus tard. Le bouton se désactive avant le premier `await`. Succès : fermer l'écran.
- [ ] **Step 4:** `flutter test` : succès. **Commit** `feat: publication d'une annonce`

### Task 5: Accueil et détail

**Files:**
- Create: `lib/screens/talent_detail_screen.dart`, `test/home_test.dart`
- Modify: `lib/screens/home_screen.dart`, `lib/widgets/talent_card.dart`, `lib/services/talent_service.dart`

**Interfaces:**
- Consumes: `filterTalents`, `requireSignIn`, `AuthService.getUser`, `deleteTalent`, `ChatScreen(receiver: UserModel)`
- Produces: `TalentDetailScreen({required Talent talent})`, `TalentCard({required Talent talent, required VoidCallback onTap})`

- [ ] **Step 1: Tests qui échouent** dans `test/home_test.dart`, base simulée avec « Cours de guitare » (Musique, Cotonou, auteur `awa`) et « Salsa » (Danse, Porto-Novo, auteur `ben`, sans fiche `users`) :
  - `'filtre par ville'` : saisir `coto` laisse « Cours de guitare » et masque « Salsa ».
  - `'aucun résultat'` : saisir `zzz` affiche « Aucun talent trouvé ».
  - `'la saisie ne relance pas la requête'` : un `TalentService` de test compte les appels à `getAllTalents()` ; après trois saisies, le compte vaut 1.
  - `'publier sans compte ouvre la connexion'` : déconnecté, toucher `Icons.add` affiche `AuthScreen`.
  - `'détail de sa propre annonce'` : connecté `awa`, « Supprimer » visible et « Contacter » absent ; confirmer supprime le document et revient à l'accueil.
  - `'détail de l\'annonce d\'un autre'` : connecté `awa` sur « Salsa », « Contacter » visible, « Supprimer » absent, auteur affiché « Utilisateur ».
- [ ] **Step 2:** `flutter test test/home_test.dart` : échec.
- [ ] **Step 3: Accueil.** Créer le flux une fois dans `initState`, appliquer `filterTalents` dans le `builder`. Retirer la loupe. « + » : `requireSignIn` puis `CreateTalentScreen`. Icône compte : connexion si déconnecté, sinon menu « Se déconnecter ». Erreur de chargement : « Impossible de charger les annonces. », sans détail technique. Au-dessus de `getAllTalents()` : `// shortcut: charge toutes les annonces, paginer au-delà de quelques centaines`.
- [ ] **Step 4: Détail.** Contenu de la maquette de la conception. « Contacter » : `requireSignIn`, puis `ChatScreen` ; si la personne qui vient de se connecter est l'auteur, rester sur le détail et afficher « Supprimer ». Suppression : `AlertDialog` de confirmation ; en cas d'échec, `SnackBar` « Suppression impossible. Vérifiez votre connexion. »
- [ ] **Step 5:** `flutter test` et `flutter analyze` : succès, aucun avertissement. **Commit** `feat: accueil filtrable et détail`

### Task 6: Chat et conversations

**Files:**
- Create: `lib/screens/conversations_screen.dart`, `test/chat_test.dart`
- Modify: `lib/services/chat_service.dart`, `lib/screens/chat_screen.dart`, `lib/screens/home_screen.dart`, `lib/widgets/chat_input.dart`

**Interfaces — Produces:**
- `String chatRoomId(String a, String b)` : identifiants triés, joints par `_`
- `ChatService` : `Stream<List<Message>> getMessages(String otherUserId)` (du plus récent au plus ancien), `Future<void> sendMessage(String receiverId, String text)`, `Stream<List<Conversation>> getConversations()` (la plus récente d'abord)
- `const ConversationsScreen()`

- [ ] **Step 1: Tests qui échouent**

```dart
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
  final message = (await room.collection('messages').get()).docs.single.data();
  expect(message['senderId'], 'awa');
  expect(message['receiverId'], 'ben');
  expect(message['text'], 'Bonjour');
});

test('un message vide n\'est pas envoyé', () async {
  await service.sendMessage('ben', '   ');
  expect((await db.collection('chat_rooms').get()).docs, isEmpty);
});
```

  Tests d'écran :
  - `'double appui : un seul message'` : deux appuis sur `Icons.send` créent un document.
  - `'un échec rend le texte'` : avec un `sendMessage` qui lève une erreur, le champ contient de nouveau le texte et « Message non envoyé. » s'affiche.
  - `'liste des conversations'` : deux conversations, la plus récente en haut ; l'interlocuteur sans fiche s'affiche « Utilisateur » ; toucher une ligne ouvre le chat.
  - `'liste vide'` : « Aucune conversation pour le moment ».

- [ ] **Step 2:** `flutter test test/chat_test.dart` : échec.
- [ ] **Step 3: Service.** Message et conversation dans un même `WriteBatch`, la conversation avec `set` complet. `getConversations` : `where('participants', arrayContains: uid)`, tri en mémoire pour éviter un index.
- [ ] **Step 4: Écrans.** `ChatScreen` prend `ChatService` par `Provider`, crée son flux dans `initState`, utilise `ListView.builder(reverse: true)` et n'a plus de `ScrollController`. L'envoi vide le champ avant d'attendre ; en cas d'erreur, il remet le texte si le champ est resté vide. `ChatInput` : `maxLength: 2000`, compteur masqué. Icône conversations sur l'accueil, derrière `requireSignIn`.
- [ ] **Step 5:** `flutter test` et `flutter analyze` : succès. **Commit** `feat: chat relié et liste des conversations`

### Task 7: Règles de sécurité

**Files:**
- Create: `firestore.rules`, `firebase.json`, `firestore-tests/package.json`, `firestore-tests/rules.test.js`
- Modify: `.gitignore` (`node_modules/`)

**Interfaces — Consumes:** les champs exacts écrits par les tâches 3, 4 et 6.

- [ ] **Step 1: Préparer.** `firebase.json` déclare `firestore.rules` et l'émulateur Firestore sur le port 8080. Installer dans `firestore-tests/` les deux outils Node du Tech Stack et leur dépendance `firebase`. Script `test` : `firebase emulators:exec --config ../firebase.json --project demo-talents --only firestore "node --test"`. Le préfixe `demo-` évite tout accès à un vrai projet. Java : `JAVA_HOME="C:/Program Files/Android/Android Studio/jbr"`.
- [ ] **Step 2: Tests qui échouent**, avec `assertSucceeds` / `assertFails`, contre des règles qui refusent tout :

| Autorisé | Refusé |
|---|---|
| visiteur lit une fiche `users` | visiteur liste `users` ; Awa écrit la fiche de Ben ; champ `email` ajouté |
| visiteur liste `talents` | visiteur publie ; Awa publie avec `userId: 'ben'` ; titre de 2 caractères ; champ `rating` ajouté ; date client |
| Awa supprime son annonce | Ben supprime l'annonce d'Awa ; Awa modifie son annonce |
| Awa et Ben lisent `awa_ben` et ses messages | Chloé lit la conversation ou ses messages |
| Awa liste ses conversations avec `array-contains` | Chloé écrit dans `awa_ben` ; `participants` différent de l'identifiant |
| Awa envoie message et conversation en un lot | `senderId: 'ben'` par Awa ; texte vide ; 2001 caractères ; modifier ou supprimer un message |

- [ ] **Step 3:** `npm test` dans `firestore-tests/` : les cas « Autorisé » échouent.
- [ ] **Step 4: Écrire les règles** selon le tableau « Sécurité » de la conception. Pour chaque création, `keys().hasOnly([...])` et `hasAll([...])` avec les champs exacts. L'appartenance se lit dans l'identifiant, ce qui marche aussi quand la conversation n'existe pas encore :

```
function inRoom(roomId) {
  return request.auth != null && request.auth.uid in roomId.split('_');
}
```

  `receiverId` doit aussi être dans `roomId.split('_')` et différer de `senderId`. La lecture de `chat_rooms` teste `resource.data.participants`, nécessaire pour autoriser la requête de liste.
- [ ] **Step 5:** `npm test` : tout passe. **Commit** `feat: règles de sécurité Firestore`

### Task 8: Firebase réel et essai complet

**Files:**
- Create: `lib/firebase_options.dart` (généré)
- Modify: `lib/main.dart`, `README.md`

- [ ] **Step 1: Porteur du projet.** Créer ou choisir le projet Firebase, activer « E-mail/Mot de passe » et Firestore (région proche des utilisateurs, définitive), puis se connecter avec `npx firebase-tools login`. Confirmer que la base est vide. **S'arrêter ici tant que ce n'est pas fait.**
- [ ] **Step 2: Relier l'app.** `dart pub global activate flutterfire_cli`, puis `flutterfire configure --platforms=android --android-package-name=com.monodebe.talentslocal`. Dans `main.dart` : `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`.
- [ ] **Step 3: Déployer les règles**, après accord explicite sur le nom du projet, car cela remplace les règles en place : `npx firebase-tools deploy --only firestore:rules --project <id confirmé>`.
- [ ] **Step 4: Essai sur deux appareils Android** (téléphones ou émulateurs), comptes A et B :
  1. A s'inscrit et publie ; B, sans compte, voit l'annonce et la filtre par ville.
  2. B touche « Contacter », s'inscrit, arrive dans le chat et écrit.
  3. A ouvre ses conversations, voit le message et répond ; B reçoit la réponse sans recharger.
  4. En mode avion, publier affiche une erreur ; après reconnexion, aucune annonce en double.
  5. A supprime son annonce : elle disparaît chez B.
- [ ] **Step 5: README** : remplacer le texte par défaut par le but de l'app et les commandes de lancement, de test et de déploiement des règles.
- [ ] **Step 6: Commit** `feat: connexion au projet Firebase`
