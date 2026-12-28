import 'package:firebase_core/firebase_core.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/contact.dart';
import 'package:talents_local/countries.dart';
import 'package:talents_local/services/zone.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/forms.dart';

/// Crée la fiche de [uid], ou modifie [profile].
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.uid, this.profile});
  final String uid;
  final Profile? profile;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _old = widget.profile;
  late final _name = TextEditingController(text: _old?.name);
  late final _headline = TextEditingController(text: _old?.headline);
  late final _city = TextEditingController(text: _old?.city);
  late final _bio = TextEditingController(text: _old?.bio);
  late final _whatsapp = TextEditingController(text: _old?.whatsapp);
  late final _phone = TextEditingController(text: _old?.phone);
  late final _email = TextEditingController(text: _old?.email);
  late String? _category = _old?.category;
  late String _country = _old?.country ?? context.read<Zone>().home;
  late String? _province = _old?.province;
  late final _region = TextEditingController(text: _old?.province);
  late String? _photoPath = _old?.photoPath;
  Uint8List? _newPhoto;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [
      _name,
      _headline,
      _region,
      _city,
      _bio,
      _whatsapp,
      _phone,
      _email,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final photos = await pickPhotos(context, 1);
    if (photos.isNotEmpty && mounted) {
      setState(() => _newPhoto = photos.first);
    }
  }

  bool get _inChad => _country == 'TD';

  Future<void> _pickCountry() async {
    final code = await pickCountry(context);
    if (code == null || code == _country || !mounted) return;
    setState(() {
      _country = code;
      _province = null;
      _region.clear();
    });
  }

  String? _phoneError(String? value) => (value ?? '').trim().isNotEmpty &&
          internationalNumber(value!, _country) == null
      ? context.tr('Numéro invalide')
      : null;

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) {
      showMessage(
          context, context.tr('Vérifiez les champs signalés en rouge.'));
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() => _busy = true);
    final email = _email.text.trim();
    try {
      final photoSent = await context.read<ProfileService>().saveProfile(
            Profile(
              uid: widget.uid,
              name: _name.text.trim(),
              headline: _headline.text.trim(),
              category: _category!,
              country: _country,
              province: _inChad ? _province! : _region.text.trim(),
              city: _city.text.trim(),
              bio: _bio.text.trim(),
              photoPath: _photoPath,
              whatsapp: internationalNumber(_whatsapp.text, _country),
              phone: internationalNumber(_phone.text, _country),
              email: email.isEmpty ? null : email,
              visible: _old?.visible ?? true,
              updatedAt: DateTime.now(),
            ),
            newPhoto: _newPhoto,
          );
      if (!photoSent && mounted) {
        showMessage(
            context,
            context.tr(
                'Fiche enregistrée, mais la photo n\'a pas pu être envoyée. '
                'Réessayez plus tard avec « Modifier ma fiche ».'));
      }
      if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
    } catch (e) {
      debugPrint('Fiche non enregistrée : $e');
      if (mounted) {
        // Le code dit la vraie cause quand ce n'est pas la connexion.
        final code = e is FirebaseException ? ' (${e.code})' : '';
        showMessage(
            context,
            context.tr(
                'Fiche non enregistrée{}. '
                'Vérifiez votre connexion, puis réessayez.',
                [code]));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _newPhoto != null || _photoPath != null;
    return FormPage(
      title: _old == null
          ? context.tr('Créer ma fiche')
          : context.tr('Modifier ma fiche'),
      formKey: _formKey,
      children: [
        Center(
          child: ClipOval(
            child: SizedBox.square(
              dimension: 120,
              child: _newPhoto != null
                  ? Image.memory(_newPhoto!, fit: BoxFit.cover)
                  : _photoPath != null
                      ? StoredPhoto(_photoPath!)
                      : ColoredBox(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: const Icon(Icons.person_outline, size: 56),
                        ),
            ),
          ),
        ),
        Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
          TextButton.icon(
            onPressed: _busy ? null : _pickPhoto,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(hasPhoto
                ? context.tr('Changer la photo')
                : context.tr('Ajouter une photo')),
          ),
          if (hasPhoto)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() => _newPhoto = _photoPath = null),
              child: Text(context.tr('Retirer')),
            ),
        ]),
        _field(_name, context.tr('Nom affiché'),
            validator: textLength(context, 2, 50),
            capitalization: TextCapitalization.words),
        _field(_headline, context.tr('Métier ou talent'),
            hint: context.tr('Ex. Couturière, guitariste'),
            validator: textLength(context, 2, 60)),
        _choice(context.tr('Catégorie'), talentCategories, _category,
            (value) => _category = value),
        InkWell(
          onTap: _busy ? null : _pickCountry,
          borderRadius: BorderRadius.circular(12),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: context.tr('Pays'),
              suffixIcon: const Icon(Icons.arrow_drop_down),
            ),
            child: Text(context.countryName(_country)),
          ),
        ),
        if (_inChad)
          _choice(context.tr('Province'), provinces, _province,
              (value) => _province = value)
        else
          _field(_region, context.tr('Région ou province'),
              validator: textLength(context, 2, 80),
              capitalization: TextCapitalization.words),
        _field(_city, context.tr('Ville'),
            validator: textLength(context, 2, 80),
            capitalization: TextCapitalization.words),
        _field(_bio, context.tr('Présentation'),
            hint:
                context.tr('Ce que vous faites, votre expérience, vos tarifs…'),
            validator: textLength(context, 10, 1000),
            maxLines: 5),
        Text(context.tr('Comment vous contacter ?'),
            style: Theme.of(context).textTheme.titleMedium),
        Text(context
            .tr('Au moins un moyen de contact. Tout le monde pourra voir '
                'ceux que vous indiquez ici.')),
        _field(
          _whatsapp,
          'WhatsApp',
          hint: _inChad
              ? context.tr('Ex. 66 00 00 00')
              : '+${countries[_country]!.dialCode} …',
          keyboard: TextInputType.phone,
          validator: (value) =>
              [_whatsapp, _phone, _email].every((c) => c.text.trim().isEmpty)
                  ? context.tr('Indiquez au moins un moyen de contact')
                  : _phoneError(value),
        ),
        _field(_phone, context.tr('Téléphone (appels)'),
            keyboard: TextInputType.phone, validator: _phoneError),
        _field(
          _email,
          context.tr('E-mail de contact'),
          keyboard: TextInputType.emailAddress,
          validator: (value) {
            final email = (value ?? '').trim();
            // Même contrôle que isEmail dans firestore.rules.
            return email.isEmpty ||
                    email.length <= 100 &&
                        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
                ? null
                : context.tr('Adresse e-mail invalide');
          },
        ),
        SubmitButton(
          label: _old == null
              ? context.tr('Publier ma fiche')
              : context.tr('Enregistrer'),
          busy: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    int maxLines = 1,
    TextInputType? keyboard,
    TextCapitalization capitalization = TextCapitalization.none,
    required FormFieldValidator<String> validator,
  }) =>
      TextFormField(
        controller: controller,
        decoration: InputDecoration(
            labelText: label, hintText: hint, alignLabelWithHint: true),
        maxLines: maxLines,
        keyboardType: keyboard,
        // Numéros et adresses se lisent de gauche à droite, même en arabe.
        textDirection: keyboard == null ? null : TextDirection.ltr,
        textCapitalization: capitalization,
        validator: validator,
      );

  Widget _choice(String label, List<String> options, String? value,
          ValueChanged<String?> onChanged) =>
      DropdownButtonFormField<String>(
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
