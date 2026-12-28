import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/countries.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/zone.dart';

extension CountryNames on BuildContext {
  String countryName(String code) {
    final country = countries[code];
    if (country == null) return code;
    return switch (Localizations.localeOf(this).languageCode) {
      'ar' => country.arabic,
      'en' => country.english,
      _ => country.french,
    };
  }

  /// Province dans la langue de l'app. Hors du Tchad, le talent l'a écrite.
  String regionName(String country, String region) =>
      country == 'TD' ? tr(region) : region;

  /// Lieu d'une fiche. Le pays s'ajoute si ce n'est pas celui de la recherche.
  String placeOf(Profile profile) => profile.placeIn(
        regionName(profile.country, profile.province),
        profile.country == watch<Zone>().country
            ? null
            : countryName(profile.country),
      );
}

/// Pays choisi, '' pour le monde entier, ou null si rien n'est choisi.
Future<String?> pickCountry(BuildContext context, {bool world = false}) =>
    Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => _CountryPicker(world: world)),
    );

class _CountryPicker extends StatefulWidget {
  const _CountryPicker({required this.world});
  final bool world;

  @override
  State<_CountryPicker> createState() => _CountryPickerState();
}

class _CountryPickerState extends State<_CountryPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final home = context.read<Zone>().home;
    final query = foldText(_query);
    final codes = [
      for (final code in countries.keys)
        if (foldText(context.countryName(code)).contains(query)) code
    ]..sort((a, b) {
        // Le pays du téléphone en tête.
        if (a == home || b == home) return a == home ? -1 : 1;
        return foldText(context.countryName(a))
            .compareTo(foldText(context.countryName(b)));
      });
    final world = widget.world && query.isEmpty;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Choisir un pays'))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: context.tr('Rechercher un pays'),
              prefixIcon: const Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: ListView(children: [
            if (world)
              ListTile(
                leading: const Icon(Icons.public),
                title: Text(context.tr('Monde entier')),
                onTap: () => Navigator.pop(context, ''),
              ),
            for (final code in codes)
              ListTile(
                leading: Icon(code == home ? Icons.near_me_outlined : null),
                title: Text(context.countryName(code)),
                onTap: () => Navigator.pop(context, code),
              ),
          ]),
        ),
      ]),
    );
  }
}
