import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/contact.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/models/talent_request.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/services/zone.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/widgets/forms.dart';

/// Publier la demande de [uid], ou modifier [current].
class EditRequestScreen extends StatefulWidget {
  const EditRequestScreen(this.uid, {super.key, this.current});
  final String uid;
  final TalentRequest? current;

  @override
  State<EditRequestScreen> createState() => _EditRequestScreenState();
}

class _EditRequestScreenState extends State<EditRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _service = context.read<ProfileService>();
  late final _old = widget.current;
  late final _text = TextEditingController(text: _old?.text);
  late final _name = TextEditingController(
      text: _old?.name ?? context.read<AuthService>().googleName);
  late final _region = TextEditingController(text: _old?.province);
  late final _city = TextEditingController(text: _old?.city);
  late final _whatsapp = TextEditingController(text: _old?.whatsapp);
  late final _phone = TextEditingController(text: _old?.phone);
  late String? _category = _old?.category;
  late String _country = _old?.country ?? context.read<Zone>().home;
  late String? _province = _old?.province;
  bool _busy = false;

  bool get _inChad => _country == 'TD';

  @override
  void dispose() {
    for (final c in [_text, _name, _region, _city, _whatsapp, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickCountry() async {
    final code = await pickCountry(context);
    if (code == null || code == _country || !mounted) return;
    setState(() {
      _country = code;
      _province = null;
      _region.clear();
    });
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      showMessage(context, done);
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Demande non enregistrée : $e');
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(
          context,
          context.tr(
              'Action impossible. Vérifiez votre connexion, puis réessayez.'));
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) {
      showMessage(
          context, context.tr('Vérifiez les champs signalés en rouge.'));
      return;
    }
    await _run(
      () => _service.saveRequest(TalentRequest(
        uid: widget.uid,
        name: _name.text.trim(),
        text: _text.text.trim(),
        category: _category!,
        country: _country,
        province: _inChad ? _province! : _region.text.trim(),
        city: _city.text.trim(),
        whatsapp: internationalNumber(_whatsapp.text, _country),
        phone: internationalNumber(_phone.text, _country),
        createdAt: DateTime.now(),
      )),
      context.tr('Votre demande est publiée.'),
    );
  }

  Future<void> _delete() async {
    if (!await confirm(context, context.tr('Supprimer votre demande ?'),
        context.tr('C\'est définitif.'),
        action: context.tr('Supprimer'))) {
      return;
    }
    if (!mounted) return;
    await _run(() => _service.deleteRequest(widget.uid),
        context.tr('Demande supprimée.'));
  }

  String? _phoneError(String? value) => (value ?? '').trim().isNotEmpty &&
          internationalNumber(value!, _country) == null
      ? context.tr('Numéro invalide')
      : null;

  @override
  Widget build(BuildContext context) => FormPage(
        title: context.tr('Je cherche'),
        formKey: _formKey,
        children: [
          TextFormField(
            controller: _text,
            decoration: InputDecoration(
              labelText: context.tr('Ce que vous cherchez'),
              hintText: context.tr('Ex. Une couturière pour un mariage samedi'),
              alignLabelWithHint: true,
            ),
            minLines: 3,
            maxLines: 6,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            validator: textLength(context, 10, 300),
          ),
          ChoiceField(context.tr('Catégorie'), talentCategories, _category,
              (value) => _category = value),
          CountryField(_country, onTap: _busy ? null : _pickCountry),
          if (_inChad)
            ChoiceField(context.tr('Province'), provinces, _province,
                (value) => _province = value)
          else
            _short(_region, context.tr('Région ou province'), 80),
          _short(_city, context.tr('Ville'), 80),
          _short(_name, context.tr('Nom affiché'), 50),
          Text(context.tr('Tout le monde verra votre demande, votre nom et '
              'vos numéros pendant 30 jours. Supprimez-la dès que vous avez '
              'trouvé.')),
          _number(
              _whatsapp,
              'WhatsApp',
              (value) =>
                  _whatsapp.text.trim().isEmpty && _phone.text.trim().isEmpty
                      ? context.tr('Indiquez au moins un moyen de contact')
                      : _phoneError(value)),
          _number(_phone, context.tr('Téléphone (appels)'), _phoneError),
          SubmitButton(
            label: context.tr('Publier ma demande'),
            busy: _busy,
            onPressed: _submit,
          ),
          if (_old != null)
            TextButton(
              onPressed: _busy ? null : _delete,
              child: Text(context.tr('Supprimer ma demande')),
            ),
        ],
      );

  Widget _short(TextEditingController controller, String label, int max) =>
      TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        textCapitalization: TextCapitalization.words,
        validator: textLength(context, 2, max),
      );

  Widget _number(TextEditingController controller, String label,
          FormFieldValidator<String> validator) =>
      TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
        keyboardType: TextInputType.phone,
        // Un numéro se lit de gauche à droite, même en arabe.
        textDirection: TextDirection.ltr,
        validator: validator,
      );
}
