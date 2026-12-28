# Talents Locaux

Annuaire des talents : un visiteur cherche une personne par pays, région et catégorie, puis la contacte directement, sans compte. Un talent s'inscrit pour publier sa fiche, ses photos, ses activités et ses liens vidéo.

Android est la seule plateforme visée pour l'instant.

## Lancer

L'app utilise le projet Firebase `talent-local-3ea09`, décrit dans `lib/firebase_options.dart` : connexions par e-mail et par Google, et Firestore. Les photos sont aussi dans Firestore, car Storage exige une carte bancaire.

```powershell
flutter pub get
flutter run
```

Google n'accepte que les clés de signature connues : l'empreinte SHA-1 de chaque nouveau PC ou de la clé de publication s'ajoute dans la console Firebase, paramètres du projet.

## Essayer sans projet Firebase

Téléphone branché, débogage USB activé. Le premier terminal garde le Firebase simulé ouvert ; ses données sont perdues à l'arrêt.

```powershell
.\essai-local.ps1
```

```powershell
flutter run -t lib/main_local.dart
```

Le bouton Google y connecte toujours le même faux compte, « Client Essai ». Pour essayer l'administration, ajouter `--dart-define=GOOGLE=fredev.cd@gmail.com`.

## Tester

```powershell
flutter test
flutter analyze
```

Règles de sécurité Firestore, sur un émulateur local (Node et Java 21 requis ; celui d'Android Studio convient) :

```powershell
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
cd firestore-tests
npm install
npm test
```

Les ports de l'essai local sont les mêmes : arrêtez-le avant.

## Déployer les règles

Remplace les règles en place dans le projet indiqué :

```powershell
firestore-tests\node_modules\.bin\firebase deploy --only firestore --project talent-local-3ea09
```

## Administration

Un seul administrateur : le compte Google `adminEmail` de `lib/services/auth_service.dart`, répété dans `firestore.rules`, qui décide vraiment. Son menu contient « Administration » : signalements, fiches, sanctions et journal. Les actions sur une fiche sont dans son menu « Plus d'options ».

Une sanction est un document `moderation/{uid}`. Un compte banni peut encore effacer ses données. Le compte de connexion lui-même se supprime dans la console Firebase, Authentication.

Pour publier, il faut une adresse confirmée et les règles acceptées (`accounts/{uid}`). Ce document compte aussi les photos et les activités, 40 de chaque au plus. Si les règles changent, augmenter `termsVersion`, et la valeur 1 de `terms` dans `firestore.rules`.

Le même menu donne le badge « Vérifié » (`verified`), que le talent perd en changeant de nom, et choisit le talent de la semaine (`featuredAt`), affiché sept jours.

## Partager une fiche

Le lien `https://talent-local-3ea09.web.app/t/<uid>` ouvre `site/fiche.html`, qui lit la fiche publique dans Firestore. Une fiche masquée ou supprimée affiche « Cette fiche n'est pas disponible ». La carte avec QR code (`lib/screens/talent_card_screen.dart`) mène au même lien : changer de domaine rendrait inutiles les cartes déjà imprimées.

## Nouveautés et « j'aime »

Le fil réunit les 3 dernières activités des 20 talents actifs récemment, dans le pays choisi ou parmi les favoris. Un « j'aime » est un document `accounts/{uid}/likes/{talent}_{activité}`, lisible par son auteur seul ; le total `likes` de l'activité change dans la même écriture, ce que les règles vérifient.

## « Je cherche »

Une demande est un document `requests/{uid}` : une seule par compte, ce qui limite les abus. L'app montre celles de moins de 30 jours. Bannir un compte efface sa demande.

## Mises à jour et avis

À l'ouverture, l'app compare son numéro de version (le nombre après `+` dans `pubspec.yaml`) à `config/app` : `play` si elle vient du Play Store, `apk` sinon. Si elle est en retard, une barre ouvre la page du Play Store ou `site/telecharger.html`. Google interdit aux apps du Play Store de se mettre à jour autrement.

Après avoir mis les fichiers d'une version dans `publication/`, mettre les APK en ligne, **puis** annoncer la version dans `tool/version.json` :

```powershell
bash tool/telechargement.sh 1.7.0
node tool/sauvegarde.mjs --restaurer tool/version.json --oui
```

N'augmenter `play` que lorsque Google a publié la version. La fenêtre d'avis de Google s'ouvre après un avis ou une activité publiés, si Google le veut bien, et seulement si l'app vient du Play Store.

## Sauvegarder la base

```powershell
node tool/sauvegarde.mjs
```

Le fichier va dans `sauvegardes/`, ignoré par Git : il contient des données personnelles. L'option `--restaurer` le remet en place. Les comptes de connexion n'y sont pas.

## Langues

Français, arabe et anglais. Le code contient le français : `context.tr('Accueil')`. Les traductions sont dans `lib/translations.dart` ; un test échoue s'il en manque une. Catégories, provinces et motifs restent enregistrés en français.

## Pays

L'app montre d'abord les talents du pays où se trouve le téléphone (réseau mobile, sinon SIM, sinon langue ; jamais le GPS), puis un autre pays ou le monde entier au choix. Les provinces du Tchad sont une liste fixe ; ailleurs, le talent écrit sa région. `lib/countries.dart` (noms et indicatifs) est généré par `tool/pays.mjs`.

## Publier une version

Augmenter `version` dans `pubspec.yaml` à chaque publication, puis :

```powershell
flutter build apk --release --split-per-abi
flutter build appbundle --release
```

Les APK se partagent directement ; l'AAB est pour le Play Store. La signature vient de `android/key.properties` et `android/talents-locaux.jks`, absents de Git : **sans une copie de ces deux fichiers, aucune mise à jour de l'app n'est possible**. Sur le Play Store, fournir cette même clé à Google lors de la création de l'app, pour que les APK partagés puissent passer à la version du Play Store ; sinon, ajouter aussi dans Firebase l'empreinte SHA-1 de la clé de Google Play, sinon la connexion Google échoue.

La politique de confidentialité et les règles d'utilisation sont dans `site/` : `firebase deploy --only hosting`.

## Icône

`node design/icones/generer.mjs <dossier>` dessine les propositions et l'icône retenue en HTML, à capturer avec Edge ou Chrome (`--headless --screenshot`).

## Documents

- [Conception](docs/superpowers/specs/2026-12-26-annuaire-talents-design.md)
- [Plan de réalisation](docs/superpowers/plans/2026-12-26-annuaire-talents.md)
