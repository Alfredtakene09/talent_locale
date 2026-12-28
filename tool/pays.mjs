// Génère lib/countries.dart : npm install libphonenumber-js, puis
// node tool/pays.mjs > lib/countries.dart && dart format lib/countries.dart
import examples from 'libphonenumber-js/mobile/examples';
import parsePhoneNumber, { getCountries, Metadata } from 'libphonenumber-js/max';

const names = Object.fromEntries(['fr', 'ar', 'en'].map((language) => [
  language, new Intl.DisplayNames([language], { type: 'region' }),
]));
const text = (value) => `'${value.replaceAll("'", "\\'")}'`;
// Le 0 de 06 se retire en France, mais fait partie du numéro au Gabon.
function trunkPrefix(code, plan) {
  const prefix = plan.nationalPrefix();
  const number = examples[code];
  if (!prefix || !number || number.startsWith(prefix)) return '';
  const parsed = parsePhoneNumber(prefix + number, code);
  return parsed?.nationalNumber === number ? prefix : '';
}

// Fixes et mobiles seulement : les numéros spéciaux ont d'autres longueurs.
function lengths(plan) {
  const found = ['FIXED_LINE', 'MOBILE', 'FIXED_LINE_OR_MOBILE']
    .flatMap((type) => plan.type(type)?.possibleLengths() ?? []);
  return [...new Set(found.length ? found : plan.possibleLengths())].sort((a, b) => a - b);
}

const rows = getCountries().filter((c) => !['AC', 'TA'].includes(c)).sort().map((code) => {
  const plan = new Metadata();
  plan.selectNumberingPlan(code);
  const { numberingPlan } = plan;
  return `  '${code}': Country('${numberingPlan.callingCode()}', ` +
    `'${trunkPrefix(code, numberingPlan)}', ` +
    `[${lengths(numberingPlan).join(', ')}], ` +
    `${text(names.fr.of(code))}, ${text(names.ar.of(code))}, ${text(names.en.of(code))}),`;
});
console.log(`// Fichier généré par tool/pays.mjs : ne pas modifier à la main.

class Country {
  const Country(this.dialCode, this.trunkPrefix, this.lengths, this.french,
      this.arabic, this.english);

  /// Indicatif, sans « + ».
  final String dialCode;

  /// Chiffres composés seulement dans le pays, comme le 0 de 06 en France.
  final String trunkPrefix;

  /// Longueurs possibles d'un numéro, sans l'indicatif.
  final List<int> lengths;
  final String french;
  final String arabic;
  final String english;
}

/// Par code ISO 3166-1.
const countries = <String, Country>{
${rows.join('\n')}
};`);
