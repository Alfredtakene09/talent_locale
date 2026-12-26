# Annuaire des talents : plan de réalisation

> Exécution : superpowers:executing-plans, en direct dans la session, sur la branche `annuaire-talents`.

**But :** un annuaire public de talents, contactables sans compte, avec photos, activités et liens vidéo.
**Architecture :** `provider` + services comme aujourd'hui ; Firestore pour les fiches et activités, Storage pour les photos ; filtrage dans l'app.
**Conception :** [annuaire des talents](../specs/2026-12-26-annuaire-talents-design.md) (valeurs, listes et limites : s'y référer).

## Contraintes

- Textes en français. Android seulement. Tests avant le code.
- `flutter pub get` et `flutter build` se lancent dans le terminal de l'utilisateur ; tests et analyse avec `--no-pub`.
- Les listes de catégories et de provinces sont identiques dans l'app et dans `firestore.rules` : un test le vérifie.

## Points de relecture

1. Numéro saisi avec espaces, `00235` ou `+235` : même numéro enregistré.
2. Lien trompeur (`https://youtube.com.evil.td`, `https://evil.td/youtube.com`) : refusé par l'app et par les règles.
3. Envoi interrompu entre les photos et l'activité : aucune photo orpheline, saisie conservée.
4. Fiche masquée : absente de l'accueil et illisible par un visiteur ; encore visible par son propriétaire.
5. Suppression du compte interrompue ou refusée faute de connexion récente : relançable, rien d'irréversible avant la vérification du mot de passe.

## Tâche 1 : modèles et fonctions pures

Fichiers : `lib/models/profile.dart`, `lib/models/post.dart`, `lib/contact.dart`, `lib/video_link.dart` ; tests `test/models_test.dart`, `test/contact_test.dart`.

- `Profile.fromMap(String uid, Map)`, `Post.fromMap(String id, Map)`, `talentCategories` (13), `provinces` (23).
- `List<Profile> filterProfiles(List<Profile>, {String query, String? category, String? province, ProfileSort sort})`, sans majuscules ni accents.
- `String? internationalNumber(String)` → `+235…` ou null ; `Uri whatsappLink(String)`, `Uri callLink(String)`, `Uri mailLink(String)`.
- `String? videoSite(String url)` → `YouTube`, `TikTok`, `Facebook`, `Instagram` ou null.

## Tâche 2 : règles

Fichiers : `firestore.rules`, `storage.rules`, `firebase.json`, `firestore-tests/rules.test.js`. Preuve : `npm test`.

## Tâche 3 : services

Fichiers : `lib/services/profile_service.dart`, `lib/services/photo_storage.dart`, `lib/services/auth_service.dart` ; test `test/profile_service_test.dart`.

- `PhotoStorage` : `upload(uid, Uint8List) → chemin`, `delete(chemin)`, `deleteAll(uid)`, `url(chemin)`.
- `ProfileService` : `visibleProfiles()`, `profile(uid)`, `posts(uid)`, `saveProfile`, `setVisible`, `addPost`, `deletePost`, `deleteAll(uid)`.
- `AuthService` : `signUp(email, password)`, `reauthenticate(password)`, `deleteAccount()`.

## Tâche 4 : accueil et fiche

Fichiers : `lib/theme.dart`, `lib/screens/home_shell.dart`, `directory_screen.dart`, `profile_screen.dart`, `lib/widgets/{profile_card,photo,contact_buttons,post_card}.dart` ; test `test/directory_test.dart`.

## Tâche 5 : Mon talent

Fichiers : `lib/screens/{my_talent,edit_profile,create_post,auth}_screen.dart` ; test `test/my_talent_test.dart`.

## Tâche 6 : retrait et vérifications

Supprimer l'ancien code et ses tests ; `flutter test --no-pub`, `flutter analyze --no-pub`, `npm test` ; README ; relecture de la branche ; APK ; essai sur le HONOR 600 avec les émulateurs.
