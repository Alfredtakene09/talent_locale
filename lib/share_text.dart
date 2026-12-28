import 'package:talents_local/models/profile.dart';

/// Page web d'une fiche : site/fiche.html, voir firebase.json.
String profileLink(String uid) => 'https://talent-local-3ea09.web.app/t/$uid';

/// Texte envoyé quand on partage une fiche : seulement ce qu'elle montre déjà.
String shareText(Profile profile, String place,
        String Function(String, [List<Object>]) tr) =>
    [
      '${profile.name}, ${profile.headline} '
          '($place)',
      if (profile.whatsapp case final number?) tr('WhatsApp : {}', [number]),
      if (profile.phone case final number?) tr('Téléphone : {}', [number]),
      if (profile.email case final email?) tr('E-mail : {}', [email]),
      tr('Trouvé sur Talents Locaux'),
      profileLink(profile.uid),
    ].join('\n');
