# Conception : premier parcours utilisable

Date : 2026-12-26. Statut : **validée le 2026-12-26**, identifiant `com.monodebe.talentslocal`.

## But

Rendre l'app utilisable de bout en bout : **se connecter → publier → voir le détail → contacter → recevoir une réponse**.
Aujourd'hui l'app ne démarre pas (Firebase non configuré) et ses écrans ne sont pas reliés.

**Réussi quand** : sur deux téléphones Android avec deux comptes, A publie une annonce, B la trouve et écrit à A, A voit le message et répond.

« Proposé » signale un choix fait par Claude, à corriger librement.

## Périmètre

Inclus :
- inscription, connexion, mot de passe oublié, déconnexion ;
- publication d'une annonce, suppression de sa propre annonce ;
- liste filtrable, page de détail ;
- chat et **liste des conversations** (sans elle, le destinataire ne saurait jamais qu'on lui a écrit) ;
- règles de sécurité Firestore.

Exclus, pour plus tard : photos, avis, modification d'annonce, profil détaillé, notifications, carte, favoris, iOS.

À faire avant une publication sur les stores, hors de ce lot : signalement et blocage, suppression de compte dans l'app, politique de confidentialité, signature de release.

## Approches étudiées

| Approche | Avantage | Inconvénient |
|---|---|---|
| **A. Compléter l'existant** (Firebase, `provider`, `services/`, `screens/`) : recommandée | Modèles, services, chat et carte d'annonce réutilisés | Mise à niveau d'Android et de Firebase nécessaire |
| B. Changer de backend (ex. Supabase) | SQL, recherche plus souple | Services et chat à réécrire, sans gain pour ce parcours |
| C. Démo avec données locales | Visible très vite, sans compte Firebase | Ni vrais comptes ni vrai chat : ne prouve pas le parcours |

## Écrans

```
Accueil  [conversations] [compte]      Détail
+-----------------------------+        +---------------------------+
| Catégorie v |  Ville        |        | Cours de guitare          |
| +-------------------------+ |        | par Awa, Cotonou          |
| | Cours de guitare        | |  --->  | Musique                   |
| | Musique · Cotonou       | |        | Description complète...   |
| |              Voir plus  | |        |                           |
| +-------------------------+ |        | [ Contacter ]             |
|                         (+) |        |  ou [ Supprimer ] (auteur)|
+-----------------------------+        +---------------------------+
```

- **Accueil** : consultable sans compte (proposé). « + », conversations et « Contacter » ouvrent la connexion si besoin, puis reprennent l'action demandée. L'icône loupe disparaît : les filtres couvrent ce lot. Message clair si aucun résultat.
- **Connexion** : un seul écran, qui bascule entre connexion et inscription. E-mail et mot de passe (proposé : gratuit et sans configuration externe ; Google ou téléphone pourront s'ajouter). Inscription : nom affiché en plus.
- **Publier** : titre (3-80 caractères), description (10-2000), une catégorie de la liste existante sans « Tous », ville (2-80). Bouton désactivé pendant l'envoi ; la saisie est conservée en cas d'erreur.
- **Détail** : nom de l'auteur, « Contacter », ou « Supprimer » avec confirmation si l'annonce est à soi.
- **Conversations** : nom de l'interlocuteur, dernier message, date ; la plus récente en haut.
- **Chat** : s'ouvre sur les derniers messages ; en cas d'échec, erreur visible et texte conservé.

Les textes restent en français, dans le style Material actuel.

## Données Firestore

```
users/{uid}               uid, username
talents/{id}              userId, title, description, categories[], location,
                          createdAt, isAvailable
chat_rooms/{uidA_uidB}    participants[], lastMessage, updatedAt
  messages/{id}           senderId, receiverId, text, timestamp
```

- **L'e-mail n'est pas copié dans `users`** : ces fiches sont lisibles par tous, l'e-mail reste dans Firebase Auth. `UserModel` se réduit à `uid` et `username` ; ses autres champs, jamais utilisés, reviendront avec leurs fonctions.
- Toutes les dates sont des dates serveur Firestore. `createdAt` est aujourd'hui un texte sans fuseau horaire, donc mal trié entre pays. Une date encore en attente du serveur s'affiche comme « maintenant ».
- L'identifiant d'annonce est généré par Firestore.
- Un message et la mise à jour de sa conversation sont écrits ensemble (`WriteBatch`).
- `rating` et `addRating` sont retirés : le calcul est faux et aucun avis n'est possible. La note disparaît de la carte.
- Aucune migration prévue : on suppose qu'il n'existe pas de données de production. **À confirmer si un projet Firebase existe déjà.**

### Filtres

Un seul flux Firestore, créé une fois ; catégorie et ville sont filtrées dans l'app (ville : « contient », sans tenir compte des majuscules). Cela corrige la requête relancée à chaque lettre et évite un index. `getTalentsByCategory` et `getTalentsByLocation` sont supprimées.
Limite : toutes les annonces sont chargées. À remplacer par une recherche paginée au-delà de quelques centaines.

## Sécurité (`firestore.rules`)

Tout est refusé par défaut, puis :

| Donnée | Lecture | Écriture |
|---|---|---|
| `users` | fiche par fiche, pas de liste | le propriétaire ; seulement `uid` et `username` |
| `talents` | tous | création avec son propre `userId`, champs et longueurs contrôlés ; suppression par l'auteur ; pas de modification |
| `chat_rooms` | les deux participants | les deux participants ; `participants` doit correspondre à l'identifiant |
| `messages` | les deux participants | création par l'expéditeur réel, 1-2000 caractères, date serveur ; ni modification ni suppression |

## Code touché

- **Nouveaux** : `services/auth_service.dart`, `screens/auth_screen.dart`, `screens/create_talent_screen.dart`, `screens/talent_detail_screen.dart`, `screens/conversations_screen.dart`, `firestore.rules`, `firebase.json`, `firebase_options.dart` (généré).
- **Modifiés** : `main.dart`, les trois modèles, les deux services, `home_screen.dart`, `chat_screen.dart`, `talent_card.dart`, `pubspec.yaml`, configuration Android.
- **Supprimés** : `home_page.dart`, `add_talent.dart`, `search_talent.dart` (ancien prototype inutilisé) et les 8 dépendances jamais importées : `firebase_storage`, `image_picker`, `cached_network_image`, `geolocator`, `google_maps_flutter`, `intl`, `url_launcher`, `share_plus`. La déclaration `assets/images/`, dossier inexistant, est retirée.

## Contraintes vérifiées

Flutter 3.47.9 refuse les versions Android actuelles du projet :

| Outil | Projet | Minimum |
|---|---|---|
| Gradle | 8.3 | 8.14 |
| Android Gradle Plugin | 8.1.0 | 8.11.1 |
| Kotlin | 1.8.22 | 2.2.20 |
| Java | absent du PATH | 17 |

Les paquets Firebase (`firebase_core` 2.32) datent aussi ; ils seront mis à niveau en même temps.
Firebase CLI, FlutterFire CLI et `adb` ne sont pas dans le PATH. iOS exige un Mac : ce lot vise Android (proposé).

## Ordre de réalisation

1. Mettre le projet sous Git, remettre Android et Firebase à niveau, obtenir une app qui démarre.
2. Comptes et règles de sécurité.
3. Publication, liste filtrée, détail, suppression.
4. Chat et conversations.
5. Essai complet sur deux appareils.

## Tests

- Unitaires : filtres catégorie et ville, identifiant de conversation identique dans les deux sens, lecture d'un message dont la date est en attente.
- Écran : validation du formulaire de publication. Le test du compteur, qui échoue, est supprimé.
- Règles, sur l'émulateur Firebase : un tiers ne lit pas une conversation, on ne publie ni n'écrit au nom d'un autre, on ne supprime pas l'annonce d'un autre.

## À fournir par le porteur du projet

1. **L'identifiant définitif de l'app.** Il lie l'app à Firebase et ne peut plus changer après publication sur le Play Store. Proposé : `com.monodebe.talentslocal`, déduit du nom du dossier.
2. **Le projet Firebase** : existant ou à créer, avec connexion par e-mail et Firestore activés. Le compte et la connexion à la console restent entre ses mains.
