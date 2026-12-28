import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/main.dart' show AskReview;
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

  Future<bool> _run(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return false;
      showMessage(context, done);
      Navigator.pop(context);
      return true;
    } catch (e) {
      debugPrint('Avis non enregistré : $e');
      if (mounted) {
        setState(() => _busy = false);
        showMessage(
            context,
            context.tr(
                'Avis non enregistré. Vérifiez votre connexion, puis réessayez.'));
      }
      return false;
    }
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    if (_rating == 0) {
      showMessage(context, context.tr('Choisissez une note de 1 à 5 étoiles.'));
      return;
    }
    final askReview = context.read<AskReview>();
    final saved = await _run(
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
      context.tr('Merci, votre avis est publié.'),
    );
    // Quelle que soit la note donnée : Google interdit de trier.
    if (saved) await askReview();
  }

  Future<void> _delete() async {
    if (!await confirm(context, context.tr('Supprimer votre avis ?'),
        context.tr('C\'est définitif.'),
        action: context.tr('Supprimer'))) {
      return;
    }
    if (!mounted) return;
    await _run(
      () => _service.deleteReview(widget.profile.uid, _auth.currentUser!.uid),
      context.tr('Avis supprimé.'),
    );
  }

  @override
  Widget build(BuildContext context) => FormPage(
        title: context.tr('Mon avis'),
        formKey: _formKey,
        children: [
          Text(context.tr('Votre avis sur {}', [widget.profile.name]),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium),
          Wrap(alignment: WrapAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: i == 1
                    ? context.tr('1 étoile')
                    : context.tr('{} étoiles', [i]),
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
            decoration: InputDecoration(
                labelText: context.tr('Commentaire (facultatif)')),
            minLines: 3,
            maxLines: 6,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            validator: textLength(context, 0, 500),
          ),
          TextFormField(
            controller: _name,
            decoration: InputDecoration(
              labelText: context.tr('Nom affiché'),
              helperText: context.tr('Votre nom et votre avis seront publics.'),
            ),
            textCapitalization: TextCapitalization.words,
            validator: textLength(context, 2, 50),
          ),
          SubmitButton(
            label: widget.current == null
                ? context.tr('Publier mon avis')
                : context.tr('Enregistrer mon avis'),
            busy: _busy,
            onPressed: _submit,
          ),
          if (widget.current != null)
            TextButton(
              onPressed: _busy ? null : _delete,
              child: Text(context.tr('Supprimer mon avis')),
            ),
        ],
      );
}
