import 'package:talents_local/countries.dart';

/// Numéro au format international (ex. +23566000000), ou null s'il est
/// inutilisable. Sans indicatif, c'est un numéro de [country].
String? internationalNumber(String input, String country) {
  final trimmed = input.trim();
  var digits = trimmed.replaceAll(RegExp(r'\D'), '');
  if (trimmed.startsWith('00')) {
    digits = digits.substring(2);
  } else if (!trimmed.startsWith('+')) {
    final Country(:dialCode, :trunkPrefix, :lengths) = countries[country]!;
    final local = digits
        .substring(digits.startsWith(trunkPrefix) ? trunkPrefix.length : 0);
    if (lengths.contains(local.length)) {
      digits = '$dialCode$local';
    } else if (lengths.contains(digits.length)) {
      digits = '$dialCode$digits';
    } else if (!digits.startsWith(dialCode) ||
        !lengths.contains(digits.length - dialCode.length)) {
      return null;
    }
  }
  return digits.length < 8 || digits.length > 15 ? null : '+$digits';
}

Uri whatsappLink(String number, String message) =>
    Uri.https('wa.me', '/${number.substring(1)}', {'text': message});

Uri callLink(String number) => Uri(scheme: 'tel', path: number);

Uri mailLink(String email) =>
    Uri(scheme: 'mailto', path: email, query: 'subject=Talents%20Locaux');
