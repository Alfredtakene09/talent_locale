import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/models/talent.dart';
import 'package:talents_local/services/talent_service.dart';

class CreateTalentScreen extends StatefulWidget {
  const CreateTalentScreen({super.key});

  @override
  State<CreateTalentScreen> createState() => _CreateTalentScreenState();
}

class _CreateTalentScreenState extends State<CreateTalentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _cityController = TextEditingController();
  late final String _talentId = context.read<TalentService>().newTalentId();
  String? _category;
  bool _busy = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  FormFieldValidator<String> _length(int min, int max) => (value) {
        final length = (value ?? '').trim().length;
        return length < min || length > max
            ? 'Entre $min et $max caractères'
            : null;
      };

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await context.read<TalentService>().createTalent(
            id: _talentId,
            title: _titleController.text,
            description: _descriptionController.text,
            category: _category!,
            location: _cityController.text,
          );
      // L'utilisateur a pu faire Retour entre-temps.
      if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Publication impossible. Vérifiez votre connexion.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Publier une annonce')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Titre'),
                validator: _length(3, 80),
              ),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                minLines: 3,
                maxLines: 8,
                validator: _length(10, 2000),
              ),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Catégorie'),
                items: [
                  for (final category in talentCategories)
                    DropdownMenuItem(value: category, child: Text(category)),
                ],
                onChanged: _busy ? null : (value) => _category = value,
                validator: (value) =>
                    value == null ? 'Choisissez une catégorie' : null,
              ),
              TextFormField(
                controller: _cityController,
                decoration: const InputDecoration(labelText: 'Ville'),
                validator: _length(2, 80),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _busy ? null : _submit,
                child: const Text('Publier'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
