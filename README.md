# Talents Locaux

Annuaire des talents : un visiteur cherche une personne par province et catégorie, puis la contacte directement, sans compte. Un talent s'inscrit pour publier sa fiche, ses photos, ses activités et ses liens vidéo.

Android est la seule plateforme visée pour l'instant.

## Lancer

L'app a besoin d'un projet Firebase avec les connexions par e-mail et par Google, Firestore et Storage activés (Storage exige le forfait Blaze).

```powershell
flutter pub get
flutter run
```

Pour Google, enregistrer aussi l'empreinte SHA-1 de la clé de signature dans la console Firebase, puis placer `google-services.json` dans `android/app` avec le plugin Gradle Google Services (`flutterfire configure` le fait).

## Essayer sans projet Firebase

Téléphone branché, débogage USB activé. Le premier terminal garde le Firebase simulé ouvert ; ses données sont perdues à l'arrêt.

```powershell
.\essai-local.ps1
```

```powershell
flutter run -t lib/main_local.dart
```

Le bouton Google y connecte toujours le même faux compte, « Client Essai ».

## Tester

```powershell
flutter test
flutter analyze
```

Règles de sécurité Firestore et Storage, sur des émulateurs locaux (Node et Java 21 requis ; celui d'Android Studio convient) :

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
firestore-tests\node_modules\.bin\firebase deploy --only "firestore,storage" --project <id-du-projet>
```

## Icône

`node design/icones/generer.mjs <dossier>` dessine les propositions et l'icône retenue en HTML, à capturer avec Edge ou Chrome (`--headless --screenshot`).

## Documents

- [Conception](docs/superpowers/specs/2026-12-26-annuaire-talents-design.md)
- [Plan de réalisation](docs/superpowers/plans/2026-12-26-annuaire-talents.md)
