/// Indicatif ajouté à un numéro saisi sans lui (Tchad).
const _countryCode = '235';

/// Numéro au format international (ex. +23566000000), ou null s'il est
/// inutilisable.
String? internationalNumber(String input) {
  final trimmed = input.trim();
  var digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (trimmed.startsWith('00')) {
    digits = digits.substring(2);
  } else if (!trimmed.startsWith('+') && digits.length == 8) {
    digits = '$_countryCode$digits';
  }
  return digits.length < 8 || digits.length > 15 ? null : '+$digits';
}

Uri whatsappLink(String number) => Uri.https('wa.me', '/${number.substring(1)}',
    {'text': 'Bonjour, je vous ai trouvé sur Talents Locaux.'});

Uri callLink(String number) => Uri(scheme: 'tel', path: number);

Uri mailLink(String email) =>
    Uri(scheme: 'mailto', path: email, query: 'subject=Talents%20Locaux');
