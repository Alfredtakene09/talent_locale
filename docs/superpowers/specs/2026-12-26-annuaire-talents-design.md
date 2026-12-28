# Conception : l'annuaire des talents

Date : 2026-12-26. Statut : **validée le 2026-12-26**. Remplace la [conception du premier parcours](2026-12-26-premier-parcours-design.md).

« Proposé » signale un choix fait par Claude, à corriger librement.

## But

Demande du porteur du projet : l'app actuelle est « trop moche ». L'accueil doit montrer les **personnes**, à trier par région et catégorie. Un visiteur les contacte directement, sans compte. Celui qui veut promouvoir ses talents s'inscrit et publie ses images, vidéos et activités.

**Réussi quand**, sur le HONOR 600 :
1. un talent s'inscrit, crée sa fiche avec photo et numéro WhatsApp, et publie une activité avec des photos et un lien vidéo ;
2. un visiteur sans compte le trouve par région et catégorie, ouvre sa fiche et arrive dans WhatsApp sur la bonne conversation ;
3. toucher la vidéo l'ouvre dans YouTube, TikTok, Facebook ou Instagram.

**Échec même si tout fonctionne** : un visiteur doit créer un compte pour contacter quelqu'un, ou une coordonnée apparaît sans que le talent l'ait voulu.

## Périmètre

Inclus : accueil, fiche publique, contact direct, inscription, création et modification de sa fiche, publications, masquage de la fiche, suppression du compte et de ses données, favoris, partage, signalement, nouveau style.

Exclus, pour plus tard : notifications, carte, plusieurs langues, envoi de vidéos dans l'app, iOS.

Avant une publication sur les stores : politique de confidentialité, signature de release.

## Approches étudiées

| Approche | Avantage | Inconvénient |
|---|---|---|
| A. Firebase, photos et vidéos envoyées dans l'app | Tout dans l'app | Les vidéos consomment vite le quota gratuit |
| B. Supabase | Gratuit sans compte de facturation | 1 Go, pause après une semaine sans activité, connexion et données à réécrire |
| **C. Firebase, photos dans l'app, vidéos par lien : choisie** | Vidéos sans coût, travail existant conservé | Compte de facturation Google nécessaire pour les photos ; la vidéo est publiée d'abord ailleurs |

## Style

Vert sombre uni `#166534`, sans dégradé (demande du 2026-12-26, à la place du violet). Repris de Natamkori Scan : cartes arrondies (16), boutons arrondis (12), en-tête en couleur. Repris de Fredev : filtres en pastilles défilantes, barre de navigation en bas, écrans vides avec icône et texte, thème clair ou sombre selon le téléphone.

Le nom affiché sous l'icône devient « Talents Locaux » (aujourd'hui `talents_local`). Le bandeau DEBUG disparaît. L'icône montre « TL », une étoile et le logo Fredev en pastille.

## Ajouts du 2026-12-26

Demandés après le premier essai : menu à gauche (bouton de fermeture, geste, Retour), et fonctions laissées au choix : favoris gardés sur le téléphone, partage d'une fiche en texte, signalement anonyme (`reports`, lu dans la console Firebase), aide et conseils de prudence.

Puis, le même jour : connexion Google, et avis des clients (1 à 5 étoiles, commentaire facultatif).

- Un avis exige un compte Google, un seul par talent, jamais sur soi. Contacter reste possible sans compte.
- L'avis est dans `profiles/{uid}/reviews/{auteur}` ; `ratingCount` et `ratingSum` sont sur la fiche. Les règles exigent que les deux changent ensemble, sans serveur.
- Le talent ne peut pas effacer un avis, seulement le signaler. Effacer un avis dans la console demande de corriger aussi `ratingCount` et `ratingSum`.

Le 2026-12-27 : photos dans Firestore (`profiles/{uid}/photos/{id}`, 700 Ko au plus, environ 100 Ko en pratique), à la place de Storage, qui exige une carte bancaire. Les passages sur Storage plus bas ne valent donc plus.

## Écrans

```
Accueil                          Fiche
+----------------------------+   +----------------------------+
| Talents Locaux             |   | <-  (photo) Awa M.         |
| [ Nom, métier, activité  ] |   | Couturière · N'Djamena     |
| (Province v) (Actifs v)    |   | Présentation...            |
| (Tous)(Couture)(Musique)>  |   | [WhatsApp][Appeler][E-mail]|
| +----------+ +----------+  |   | Photos   [ ][ ][ ]         |
| | photo    | | photo    |  |   | Activités                  |
| | Awa M.   | | Issa D.  |  |   |  Nouvelle collection       |
| | Couture..| | Guitar.. |  |   |  [photos]                  |
| | N'Djamena| | Moundou  |  |   |  [> Voir sur YouTube]      |
| +----------+ +----------+  |   +----------------------------+
| Accueil    Mon talent      |
+----------------------------+
```

- **Accueil** : fiches visibles en grille de 2 colonnes. Recherche sur le nom, le métier, la présentation et la ville, sans tenir compte des majuscules ni des accents. Filtres combinables : province et catégorie. Tri : actifs récemment (par défaut) ou nom. Si rien ne correspond : message et bouton « Effacer les filtres ». Sans photo, la carte montre les initiales sur fond coloré.
- **Fiche** : seuls les boutons de contact renseignés apparaissent. WhatsApp s'ouvre avec un message prêt : « Bonjour, je vous ai trouvé sur Talents Locaux. » Si aucune app ne peut ouvrir le lien, le numéro ou l'e-mail est affiché et copiable. La galerie « Photos » réunit celles des activités ; toucher une photo l'agrandit.
- **Mon talent** : sans compte, une explication courte et « Promouvoir mon talent », qui ouvre l'inscription. Connecté sans fiche : le formulaire de fiche. Avec une fiche : son aperçu, « Modifier », « Publier une activité », suppression d'une activité, « Masquer ma fiche », « Se déconnecter », « Supprimer mon compte ».
- **Formulaire de fiche** : photo (facultative), nom (2-50 caractères), métier ou talent (2-60), catégorie, province, ville (2-80), présentation (10-1000), WhatsApp, téléphone, e-mail de contact. **Au moins un moyen de contact est obligatoire.** Une phrase rappelle que ces coordonnées seront visibles par tous. L'e-mail de connexion n'est jamais repris automatiquement.
- **Formulaire d'activité** : texte (3-1000 caractères), 0 à 5 photos, un lien vidéo facultatif. Avancement visible pendant l'envoi ; la saisie est conservée en cas d'échec.

### Liens vidéo

Acceptés (proposé) : adresses `https` de YouTube, TikTok, Facebook et Instagram, y compris les formes courtes (`youtu.be`, `vm.tiktok.com`, `fb.watch`). Les autres sont refusées avec un message clair, pour éviter les liens trompeurs. La vidéo s'ouvre dans son app ou le navigateur, sans lecture intégrée.

### Numéros

Repris de Fredev : un numéro local de 8 chiffres reçoit l'indicatif **+235** ; un numéro international est gardé tel quel. Le numéro est enregistré au format international.

### Listes

- **Provinces** : les 23 du Tchad (Barh el Gazel, Batha, Borkou, Chari-Baguirmi, Ennedi-Est, Ennedi-Ouest, Guéra, Hadjer-Lamis, Kanem, Lac, Logone Occidental, Logone Oriental, Mandoul, Mayo-Kebbi Est, Mayo-Kebbi Ouest, Moyen-Chari, N'Djamena, Ouaddaï, Salamat, Sila, Tandjilé, Tibesti, Wadi Fira).
- **Catégories** (proposé) : Couture et mode, Coiffure et beauté, Cuisine et pâtisserie, Musique, Danse et théâtre, Photo et vidéo, Arts et design, Artisanat, Bâtiment et réparation, Informatique, Cours et formation, Sport, Autre.

## Données

```
Firestore
profiles/{uid}            name, headline, category, province, city, bio,
                          photoPath?, whatsapp?, phone?, email?,
                          visible, createdAt, updatedAt
  posts/{postId}          text, photoPaths[0..5], videoUrl?, createdAt

Storage
profiles/{uid}/{fichier}.jpg
```

- Une fiche par compte. Publier une activité met aussi à jour `updatedAt`, qui sert au tri « actifs récemment ».
- On enregistre le **chemin** des photos, pas une adresse web : une fiche ne peut donc pas afficher une image hébergée ailleurs.
- Les photos sont réduites avant l'envoi (1600 px au plus, qualité 80). Si l'écriture de l'activité échoue, les photos déjà envoyées sont supprimées.
- Supprimer une activité supprime ses photos. Supprimer le compte supprime photos, activités et fiche, puis le compte ; l'opération peut être relancée si elle est interrompue. Firebase peut exiger de ressaisir le mot de passe.
- L'app charge toutes les fiches visibles et filtre sur le téléphone, comme aujourd'hui. À paginer au-delà de quelques centaines de fiches.
- Aucune migration : aucun projet Firebase réel n'existe, seules des données d'essai sont concernées.

## Sécurité

Tout est refusé par défaut, puis :

| Donnée | Lecture | Écriture |
|---|---|---|
| `profiles` | tous si `visible` ; toujours pour le propriétaire | le propriétaire ; champs, longueurs, listes, dates serveur et présence d'un contact contrôlés |
| `posts` | tous si la fiche est visible ; toujours pour le propriétaire | création et suppression par le propriétaire ; 5 photos au plus, chemins de son propre dossier, lien vidéo d'un site accepté |
| Photos (Storage) | tous, fichier par fichier, sans liste | le propriétaire, dans son dossier ; images de 5 Mo au plus |

Limites connues :
- Les numéros ne sont pas vérifiés : quelqu'un peut publier celui d'un autre. Le signalement est donc nécessaire avant les stores.
- Les coordonnées publiques peuvent être recopiées par des robots.
- Une photo dont on connaît déjà l'adresse reste accessible si la fiche est masquée ; elle ne l'est plus si elle est supprimée.

## Code touché

- **Retirés** : messagerie (`chat_*`, `conversation*`, `message.dart`), annonces (`talent*`, `create_talent_screen.dart`), collection `users`, et leurs tests et règles. Ils restent dans l'historique Git.
- **Conservés** : connexion et inscription (sans le nom, qui passe dans la fiche), configuration Android, essai local.
- **Nouveaux** : modèles, services et écrans des fiches et activités, thème, `storage.rules`.
- **Dépendances** : `firebase_storage`, `image_picker`, `cached_network_image`, `url_launcher`.
- **Essai local** : l'émulateur Storage s'ajoute aux deux autres. **Tout peut donc être réalisé et essayé sur le téléphone sans compte de facturation.**

## Ordre de réalisation

1. Thème, modèles, accueil et fiche publique avec contact.
2. Inscription, formulaire de fiche, « Mon talent ».
3. Activités, photos, liens vidéo.
4. Masquage et suppression du compte ; retrait de l'ancien code.
5. Essai sur le HONOR 600 avec l'émulateur, puis avec le vrai projet Firebase.

## Tests

- Unitaires : recherche et filtres combinés, accents, numéros +235, liens vidéo acceptés et refusés.
- Écrans : visiteur sans compte jusqu'au contact, boutons absents si non renseignés, contact obligatoire, saisie conservée après un échec.
- Règles, sur émulateur : fiche masquée illisible, écriture sur la fiche d'un autre refusée, chemin de photo d'un autre refusé, fichier trop lourd ou non image refusé.

## À fournir par le porteur du projet

1. Rien pour commencer.
2. Pour la mise en ligne : le projet Firebase avec Authentication, Firestore et Storage, au forfait Blaze (compte de facturation), et une alerte de budget. Le quota gratuit de Storage ne vaut que pour `us-central1`, `us-west1` et `us-east1` ; la région est définitive.
3. Un logo, si vous en avez un.
