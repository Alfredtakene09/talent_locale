// Mêmes adresses que isVideo dans firestore.rules.
final _sites = {
  'YouTube': RegExp(r'^https://(((www|m)\.)?youtube\.com|youtu\.be)/\S+$'),
  'TikTok': RegExp(r'^https://((www|m|vm|vt)\.)?tiktok\.com/\S+$'),
  'Facebook':
      RegExp(r'^https://(((www|m|web)\.)?facebook\.com|fb\.watch)/\S+$'),
  'Instagram': RegExp(r'^https://(www\.)?instagram\.com/\S+$'),
};

/// Site d'un lien vidéo accepté, ou null.
String? videoSite(String url) {
  for (final MapEntry(key: site, value: pattern) in _sites.entries) {
    if (pattern.hasMatch(url)) return site;
  }
  return null;
}
