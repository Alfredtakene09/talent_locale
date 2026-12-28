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

final _youtubeId = RegExp(
    r'(?:youtu\.be/|[?&]v=|/(?:shorts|embed|live)/)([A-Za-z0-9_-]{11})(?![A-Za-z0-9_-])');

/// Image d'une vidéo YouTube, ou null. Les autres sites n'en donnent pas
/// l'adresse sans clé.
String? youtubePreview(String url) {
  if (videoSite(url) != 'YouTube') return null;
  final id = _youtubeId.firstMatch(url)?[1];
  return id == null ? null : 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
}
