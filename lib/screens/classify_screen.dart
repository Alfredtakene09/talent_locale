import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/moderation_service.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/widgets/forms.dart';
import 'package:talents_local/widgets/moderation.dart';

/// L'administrateur range une fiche dans la bonne catégorie et le bon lieu.
class ClassifyScreen extends StatefulWidget {
  const ClassifyScreen(this.profile, {super.key});
  final Profile profile;

  @override
  State<ClassifyScreen> createState() => _ClassifyScreenState();
}

class _ClassifyScreenState extends State<ClassifyScreen> {
  final _formKey = GlobalKey<FormState>();
  late String? _category = widget.profile.category;
  late String _country = widget.profile.country;
  late String? _province = widget.profile.province;
  late final _region = TextEditingController(text: widget.profile.province);
  bool _busy = false;

  @override
  void dispose() {
    _region.dispose();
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

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final saved = await moderate(
      context,
      action: (admin) => context.read<ModerationService>().classify(
            admin,
            widget.profile,
            category: _category!,
            country: _country,
            province: _country == 'TD' ? _province! : _region.text.trim(),
          ),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: widget.profile.name,
        formKey: _formKey,
        children: [
          ChoiceField(context.tr('Catégorie'), talentCategories, _category,
              (value) => _category = value),
          CountryField(_country, onTap: _busy ? null : _pickCountry),
          if (_country == 'TD')
            ChoiceField(context.tr('Province'), provinces, _province,
                (value) => _province = value)
          else
            TextFormField(
              controller: _region,
              decoration:
                  InputDecoration(labelText: context.tr('Région ou province')),
              textCapitalization: TextCapitalization.words,
              validator: textLength(context, 2, 80),
            ),
          SubmitButton(
            label: context.tr('Enregistrer'),
            busy: _busy,
            onPressed: _submit,
          ),
        ],
      );
}
