import 'package:talents_local/models/profile.dart';

/// Texte envoyé quand on partage une fiche : seulement ce qu'elle montre déjà.
String shareText(Profile profile, String Function(String, [List<Object>]) tr) =>
    [
      '${profile.name}, ${profile.headline} '
          '(${profile.placeIn(tr(profile.province))})',
      if (profile.whatsapp case final number?) tr('WhatsApp : {}', [number]),
      if (profile.phone case final number?) tr('Téléphone : {}', [number]),
      if (profile.email case final email?) tr('E-mail : {}', [email]),
      tr('Trouvé sur Talents Locaux'),
    ].join('\n');
