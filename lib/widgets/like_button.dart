import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/widgets/common.dart';

/// « J'aime » d'une activité de [uid], avec le total. Un pouce : le cœur sert
/// déjà aux favoris.
class LikeButton extends StatefulWidget {
  const LikeButton(this.uid, this.post, {super.key});
  final String uid;
  final Post post;

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton> {
  late final _auth = context.read<AuthService>();
  late final _service = context.read<ProfileService>();
  bool _liked = false;
  bool _busy = false;

  /// Écart avec le total reçu, le temps que le serveur envoie le nouveau.
  int _change = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(LikeButton old) {
    super.didUpdateWidget(old);
    if (old.post.id != widget.post.id) {
      _liked = false;
      _change = 0;
      _load();
    } else if (old.post.likes != widget.post.likes) {
      _change = 0;
    }
  }

  Future<void> _load() async {
    final user = _auth.currentUser;
    if (user == null || user.uid == widget.uid) return;
    final id = widget.post.id;
    try {
      final liked = await _service.isLiked(user.uid, widget.uid, id);
      if (mounted && !_busy && id == widget.post.id) {
        setState(() => _liked = liked);
      }
    } catch (e) {
      debugPrint('« J\'aime » illisible : $e');
    }
  }

  Future<void> _toggle() async {
    if (_busy) return;
    if (_auth.currentUser == null) {
      if (!await confirm(
          context,
          context.tr('J\'aime'),
          context.tr('Pour compter chaque personne une seule fois, '
              'connectez-vous avec un compte Google.'),
          action: context.tr('Continuer avec Google'))) {
        return;
      }
      try {
        if (!await _auth.signInWithGoogle()) return;
        // Déjà aimée avec ce compte : ne pas la retirer.
        await _load();
        if (_liked) return;
      } catch (e) {
        debugPrint('Connexion impossible : $e');
        _failed();
        return;
      }
    }
    if (!mounted) return;
    final by = _auth.currentUser!.uid;
    if (by == widget.uid) return;
    if (!_auth.isConfirmed) {
      showMessage(
          context, context.tr('Confirmez d\'abord votre adresse e-mail.'));
      return;
    }
    final liked = !_liked;
    setState(() {
      _busy = true;
      _liked = liked;
      _change += liked ? 1 : -1;
    });
    try {
      await _service.setLiked(by, widget.uid, widget.post.id, liked);
    } catch (e) {
      debugPrint('« J\'aime » non enregistré : $e');
      if (mounted) {
        setState(() {
          _liked = !liked;
          _change = 0;
        });
      }
      _failed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _failed() {
    if (!mounted) return;
    showMessage(
        context,
        context.tr(
            'Action impossible. Vérifiez votre connexion, puis réessayez.'));
  }

  @override
  Widget build(BuildContext context) {
    final mine = _auth.currentUser?.uid == widget.uid;
    final total = widget.post.likes + _change;
    return Tooltip(
      message: context.tr('J\'aime'),
      child: Semantics(
        selected: _liked,
        child: TextButton.icon(
          onPressed: mine ? null : _toggle,
          icon: Icon(_liked ? Icons.thumb_up : Icons.thumb_up_outlined),
          label: Text('$total'),
        ),
      ),
    );
  }
}
