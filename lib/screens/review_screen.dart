import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/models/review.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/forms.dart';
import 'package:talents_local/widgets/reviews.dart';

/// Donner un avis, ou modifier [current].
class ReviewScreen extends StatefulWidget {
  const ReviewScreen(this.profile, {super.key, this.current});
  final Profile profile;
  final Review? current;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _auth = context.read<AuthService>();
  late final _service = context.read<ProfileService>();
  late final _name = TextEditingController(
      text: widget.current?.authorName ?? _auth.googleName);
  late final _text = TextEditingController(text: widget.current?.text);
  late int _rating = widget.current?.rating ?? 0;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      showMessage(context, done);
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Avis non enregistré : $e');
      if (mounted) {
        setState(() => _busy = false);
        showMessage(context,
            'Avis non enregistré. Vérifiez votre connexion, puis réessayez.');
      }
    }
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    if (_rating == 0) {
      showMessage(context, 'Choisissez une note de 1 à 5 étoiles.');
      return;
    }
    await _run(
      () => _service.saveReview(
        widget.profile.uid,
        Review(
          authorUid: _auth.currentUser!.uid,
          authorName: _name.text.trim(),
          rating: _rating,
          text: _text.text.trim(),
          updatedAt: DateTime.now(),
        ),
      ),
      'Merci, votre avis est publié.',
    );
  }

  Future<void> _delete() async {
    if (!await confirm(context, 'Supprimer votre avis ?', 'C\'est définitif.',
        action: 'Supprimer')) {
      return;
    }
    if (!mounted) return;
    await _run(
      () => _service.deleteReview(widget.profile.uid, _auth.currentUser!.uid),
      'Avis supprimé.',
    );
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: 'Mon avis',
        formKey: _formKey,
        children: [
          Text('Votre avis sur ${widget.profile.name}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium),
          Wrap(alignment: WrapAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: i == 1 ? '1 étoile' : '$i étoiles',
                isSelected: i == _rating,
                iconSize: 40,
                color: starColor,
                // Même jaune une fois choisie.
                style: IconButton.styleFrom(foregroundColor: starColor),
                icon: Icon(i <= _rating
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded),
                onPressed: _busy ? null : () => setState(() => _rating = i),
              ),
          ]),
          TextFormField(
            controller: _text,
            decoration:
                const InputDecoration(labelText: 'Commentaire (facultatif)'),
            minLines: 3,
            maxLines: 6,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            validator: textLength(0, 500),
          ),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Nom affiché',
              helperText: 'Votre nom et votre avis seront publics.',
            ),
            textCapitalization: TextCapitalization.words,
            validator: textLength(2, 50),
          ),
          SubmitButton(
            label: widget.current == null
                ? 'Publier mon avis'
                : 'Enregistrer mon avis',
            busy: _busy,
            onPressed: _submit,
          ),
          if (widget.current != null)
            TextButton(
              onPressed: _busy ? null : _delete,
              child: const Text('Supprimer mon avis'),
            ),
        ],
      );
}
