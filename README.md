# Talents Locaux

Application Flutter pour découvrir des talents près de chez soi, publier une annonce et contacter son auteur.

Android est la seule plateforme visée pour l'instant.

## Lancer

L'app a besoin d'un projet Firebase avec la connexion par e-mail et mot de passe et Firestore activés.

```powershell
flutter pub get
flutter run
```

## Essayer sans projet Firebase

Téléphone branché, débogage USB activé. Le premier terminal garde le Firebase simulé ouvert ; ses données sont perdues à l'arrêt.

```powershell
.\essai-local.ps1
```

```powershell
flutter run -t lib/main_local.dart
```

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

## Déployer les règles

Remplace les règles en place dans le projet indiqué :

```powershell
firestore-tests\node_modules\.bin\firebase deploy --only firestore:rules --project <id-du-projet>
```

## Documents

- [Conception](docs/superpowers/specs/2026-12-26-premier-parcours-design.md)
- [Plan de réalisation](docs/superpowers/plans/2026-12-26-premier-parcours.md)
