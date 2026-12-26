import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/models/talent.dart';
import 'package:talents_local/models/user.dart';
import 'package:talents_local/screens/auth_screen.dart';
import 'package:talents_local/screens/chat_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/talent_service.dart';

class TalentDetailScreen extends StatefulWidget {
  final Talent talent;

  const TalentDetailScreen({super.key, required this.talent});

  @override
  State<TalentDetailScreen> createState() => _TalentDetailScreenState();
}

class _TalentDetailScreenState extends State<TalentDetailScreen> {
  late final Future<UserModel> _author;
  bool _busy = false;

  bool get _isMine =>
      context.read<AuthService>().currentUser?.uid == widget.talent.userId;

  @override
  void initState() {
    super.initState();
    final uid = widget.talent.userId;
    _author = context
        .read<AuthService>()
        .getUser(uid)
        .catchError((_) => UserModel(uid: uid, username: 'Utilisateur'));
  }

  Future<void> _contact() async {
    if (!await requireSignIn(context) || !mounted) return;
    if (_isMine) {
      // L'auteur vient de se connecter : afficher « Supprimer ».
      setState(() {});
      return;
    }
    setState(() => _busy = true);
    final author = await _author;
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ModalRoute.of(context)!.isCurrent) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(receiver: author)),
    );
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer cette annonce ?'),
        content: const Text('Cette action est définitive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await context.read<TalentService>().deleteTalent(widget.talent.id);
      // L'utilisateur a pu faire Retour entre-temps.
      if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Suppression impossible. Vérifiez votre connexion.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final talent = widget.talent;
    return Scaffold(
      appBar: AppBar(title: const Text('Annonce')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(talent.title,
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            FutureBuilder<UserModel>(
              future: _author,
              builder: (context, snapshot) => Text(
                'par ${snapshot.data?.username ?? '…'}, ${talent.location}',
              ),
            ),
            const SizedBox(height: 8),
            Text(talent.categories.join(', ')),
            const SizedBox(height: 16),
            Text(talent.description),
            const SizedBox(height: 24),
            if (_isMine)
              OutlinedButton(
                onPressed: _busy ? null : _delete,
                child: const Text('Supprimer'),
              )
            else
              ElevatedButton(
                onPressed: _busy ? null : _contact,
                child: const Text('Contacter'),
              ),
          ],
        ),
      ),
    );
  }
}
