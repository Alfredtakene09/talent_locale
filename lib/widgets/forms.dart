import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/services/photos.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/country_picker.dart';

/// Vérifie la longueur d'un champ, sans les espaces autour.
FormFieldValidator<String> textLength(BuildContext context, int min, int max) =>
    (value) {
      final length = (value ?? '').trim().length;
      return length < min || length > max
          ? context.tr('Entre {} et {} caractères', [min, max])
          : null;
    };

/// Photos choisies dans le téléphone, sans celles que le serveur refuserait.
Future<List<Uint8List>> pickPhotos(BuildContext context, int limit) async {
  try {
    final photos = await context.read<Photos>().pick(limit);
    final accepted = [
      for (final photo in photos)
        if (photo.length <= maxPhotoBytes) photo,
    ];
    if (accepted.length < photos.length && context.mounted) {
      showMessage(
          context, context.tr('Photo trop lourde. Essayez avec une autre.'));
    }
    return accepted;
  } on PlatformException catch (e) {
    debugPrint('Choix de photo impossible : ${e.code}');
    if (context.mounted) {
      showMessage(context, context.tr('Impossible d\'ouvrir vos photos.'));
    }
    return [];
  }
}

/// Bouton d'envoi, remplacé par l'avancement pendant l'opération.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
    this.progress,
  });
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  final String? progress;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: busy ? null : onPressed,
        child: Text(busy ? progress ?? context.tr('Envoi en cours…') : label),
      );
}

/// Page de formulaire : champs espacés, lisibles sur petit écran.
class FormPage extends StatelessWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
  });
  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        // Tous les champs restent construits : la validation les atteint tous.
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final child in children) ...[
                  child,
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        ),
      );
}

/// Choix obligatoire dans une liste courte.
class ChoiceField extends StatelessWidget {
  const ChoiceField(this.label, this.options, this.value, this.onChanged,
      {super.key});
  final String label;
  final List<String> options;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final option in options)
            DropdownMenuItem(value: option, child: Text(context.tr(option))),
        ],
        onChanged: onChanged,
        validator: (value) => value == null ? context.tr('Choix requis') : null,
      );
}

/// Pays choisi, à toucher pour en changer.
class CountryField extends StatelessWidget {
  const CountryField(this.country, {super.key, required this.onTap});
  final String country;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: context.tr('Pays'),
            suffixIcon: const Icon(Icons.arrow_drop_down),
          ),
          child: Text(context.countryName(country)),
        ),
      );
}
