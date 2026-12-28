import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/models/review.dart';
import 'package:talents_local/screens/review_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/publish_gate.dart';
import 'package:talents_local/widgets/report.dart';

const starColor = Color(0xFFF59E0B);

/// « ★ 4,5 (12) ». À n'afficher que s'il y a au moins un avis.
class RatingLabel extends StatelessWidget {
  const RatingLabel(this.profile, {super.key, this.color});
  final Profile profile;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final average = profile.rating.toStringAsFixed(1).replaceAll(
        '.', Localizations.localeOf(context).languageCode == 'en' ? '.' : ',');
    return Semantics(
      label:
          context.tr('Note {} sur 5, {} avis', [average, profile.ratingCount]),
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.star_rounded, size: 18, color: starColor),
        const SizedBox(width: 2),
        Text('$average (${profile.ratingCount})',
            style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

/// Les avis d'une fiche, et le bouton pour donner le sien.
class ReviewsSection extends StatefulWidget {
  const ReviewsSection(this.profile, {super.key, this.onDelete});
  final Profile profile;

  /// Pour l'administrateur.
  final ValueChanged<Review>? onDelete;

  @override
  State<ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<ReviewsSection> {
  late final _service = context.read<ProfileService>();
  late final _auth = context.read<AuthService>();
  // shortcut: tous les avis d'un coup, paginer au-delà d'une centaine
  late final _reviews = _service.reviews(widget.profile.uid);
  bool _busy = false;

  Future<void> _write() async {
    if (!_auth.hasGoogle &&
        !await confirm(
            context,
            context.tr('Donner un avis'),
            context.tr(
                'Pour éviter les faux avis, connectez-vous avec un compte Google. '
                'Votre adresse e-mail ne sera pas affichée.'),
            action: context.tr('Continuer avec Google'))) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      if (!_auth.hasGoogle && !await _auth.signInWithGoogle()) return;
      final uid = _auth.currentUser!.uid;
      if (uid == widget.profile.uid) {
        if (mounted) {
          showMessage(context,
              context.tr('Vous ne pouvez pas noter votre propre talent.'));
        }
        return;
      }
      if (!mounted || !await readyToPublish(context)) return;
      final current = await _service.review(widget.profile.uid, uid);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ReviewScreen(widget.profile, current: current)),
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) showMessage(context, context.tr(authErrorMessage(e)));
    } catch (e) {
      debugPrint('Avis impossible : $e');
      if (mounted) {
        showMessage(context, context.tr('Une erreur est survenue. Réessayez.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Review>>(
        stream: _reviews,
        builder: (context, snapshot) {
          final uid = _auth.currentUser?.uid;
          final reviews = snapshot.data ?? [];
          final mine = reviews.any((r) => r.authorUid == uid);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(context.tr('Avis')),
              if (snapshot.hasError)
                Text(context.tr('Impossible de charger les avis.'))
              else if (snapshot.hasData && reviews.isEmpty)
                Text(context.tr('Aucun avis pour le moment.')),
              for (final review in reviews)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ReviewCard(
                    review,
                    onReport: review.authorUid == uid
                        ? null
                        : () => reportContent(context, widget.profile.uid,
                            reviewUid: review.authorUid),
                    onDelete: widget.onDelete == null
                        ? null
                        : () => widget.onDelete!(review),
                  ),
                ),
              if (uid != widget.profile.uid)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _write,
                    icon: const Icon(Icons.rate_review_outlined),
                    label: Text(mine
                        ? context.tr('Modifier mon avis')
                        : context.tr('Donner mon avis')),
                  ),
                ),
            ],
          );
        },
      );
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(this.review, {required this.onReport, this.onDelete});
  final Review review;
  final VoidCallback? onDelete;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(review.authorName,
                        textDirection: directionOf(review.authorName),
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    tooltip: context.tr('Supprimer cet avis'),
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: onDelete,
                  ),
                if (onReport == null)
                  const SizedBox(height: 48)
                else
                  IconButton(
                    tooltip: context.tr('Signaler cet avis'),
                    icon: const Icon(Icons.flag_outlined, size: 20),
                    onPressed: onReport,
                  ),
              ]),
              Row(children: [
                Semantics(
                  label: context.tr('{} sur 5', [review.rating]),
                  child: Row(children: [
                    for (var i = 1; i <= 5; i++)
                      Icon(
                        i <= review.rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 18,
                        color: starColor,
                      ),
                  ]),
                ),
                const SizedBox(width: 8),
                Text(shortDate(context, review.updatedAt),
                    style: Theme.of(context).textTheme.bodySmall),
              ]),
              if (review.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: 8, end: 12),
                  child: Text(review.text,
                      textDirection: directionOf(review.text)),
                ),
            ],
          ),
        ),
      );
}
