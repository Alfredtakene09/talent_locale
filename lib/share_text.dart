import 'package:talents_local/models/profile.dart';

/// Texte envoyé quand on partage une fiche : seulement ce qu'elle montre déjà.
String shareText(Profile profile) => [
      '${profile.name}, ${profile.headline} (${profile.place})',
      if (profile.whatsapp != null) 'WhatsApp : ${profile.whatsapp}',
      if (profile.phone != null) 'Téléphone : ${profile.phone}',
      if (profile.email != null) 'E-mail : ${profile.email}',
      'Trouvé sur Talents Locaux',
    ].join('\n');
