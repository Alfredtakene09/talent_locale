import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/contact.dart';
import 'package:talents_local/main.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/share_text.dart';
import 'package:talents_local/theme.dart';
import 'package:talents_local/video_link.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/profile_grid.dart';

/// Fiche publique d'un talent.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen(this.profile, {super.key});
  final Profile profile;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(profile.name),
          actions: [
            FavoriteButton(profile),
            IconButton(
              tooltip: 'Partager cette fiche',
              icon: const Icon(Icons.share_outlined),
              onPressed: () => shareProfile(context, profile),
            ),
            IconButton(
              tooltip: 'Signaler cette fiche',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => _report(context, profile),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [ProfileDetails(profile)],
        ),
      );
}

Future<void> shareProfile(BuildContext context, Profile profile) async {
  try {
    await context.read<ShareText>()(shareText(profile));
  } catch (e) {
    debugPrint('Partage impossible : $e');
    if (context.mounted) {
      showMessage(context, 'Partage impossible sur cet appareil.');
    }
  }
}

Future<void> _report(BuildContext context, Profile profile) async {
  final service = context.read<ProfileService>();
  final reason = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Pourquoi signaler cette fiche ?'),
      children: [
        for (final reason in reportReasons)
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            onPressed: () => Navigator.pop(context, reason),
            child: Text(reason),
          ),
        SimpleDialogOption(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          onPressed: () => Navigator.pop(context),
          child: Text('Annuler',
              style: TextStyle(color: Theme.of(context).colorScheme.primary)),
        ),
      ],
    ),
  );
  if (reason == null) return;
  var message = 'Merci, votre signalement a été envoyé.';
  try {
    await service.report(profile.uid, reason);
  } catch (e) {
    debugPrint('Signalement non envoyé : $e');
    message = 'Signalement non envoyé. Vérifiez votre connexion.';
  }
  if (context.mounted) showMessage(context, message);
}

/// Contenu d'une fiche. [actions] et [onDeletePost] servent au propriétaire.
class ProfileDetails extends StatefulWidget {
  const ProfileDetails(this.profile,
      {super.key, this.actions = const [], this.onDeletePost});
  final Profile profile;
  final List<Widget> actions;
  final ValueChanged<Post>? onDeletePost;

  @override
  State<ProfileDetails> createState() => _ProfileDetailsState();
}

class _ProfileDetailsState extends State<ProfileDetails> {
  late final Stream<List<Post>> _posts =
      context.read<ProfileService>().posts(widget.profile.uid);

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // La photo déborde du bandeau.
        SizedBox(
          height: 168,
          child: Stack(alignment: Alignment.bottomCenter, children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 104,
              child: ColoredBox(color: brandColor),
            ),
            Container(
              width: 128,
              height: 128,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: theme.colorScheme.surface),
              child: ClipOval(child: ProfilePhoto(profile, fontSize: 40)),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(profile.name,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall),
              Text('${profile.headline} · ${profile.place}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 16),
              ContactButtons(profile),
              ...widget.actions,
              const SizedBox(height: 16),
              Text(profile.bio),
              StreamBuilder<List<Post>>(
                stream: _posts,
                builder: (context, snapshot) => _activities(snapshot),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _activities(AsyncSnapshot<List<Post>> snapshot) {
    if (snapshot.hasError) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text('Impossible de charger les activités.'),
      );
    }
    final posts = snapshot.data ?? [];
    final photos = [for (final post in posts) ...post.photoPaths];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photos.isNotEmpty) ...[
          const _SectionTitle('Photos'),
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: photos.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (_, index) => SizedBox(
                width: 104,
                child: _PhotoTile(photos, index, width: 312),
              ),
            ),
          ),
        ],
        if (posts.isNotEmpty) const _SectionTitle('Activités'),
        for (final post in posts)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _PostCard(post, onDelete: widget.onDeletePost),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );
}

/// Boutons des seuls moyens de contact renseignés.
class ContactButtons extends StatelessWidget {
  const ContactButtons(this.profile, {super.key});
  final Profile profile;

  @override
  Widget build(BuildContext context) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          if (profile.whatsapp case final number?)
            FilledButton.icon(
              // Vert WhatsApp foncé, lisible avec du texte blanc.
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0B7A5B),
                  foregroundColor: Colors.white),
              icon: const Icon(Icons.chat_outlined),
              label: const Text('WhatsApp'),
              onPressed: () => _open(context, whatsappLink(number), number),
            ),
          if (profile.phone case final number?)
            OutlinedButton.icon(
              icon: const Icon(Icons.call_outlined),
              label: const Text('Appeler'),
              onPressed: () => _open(context, callLink(number), number),
            ),
          if (profile.email case final email?)
            OutlinedButton.icon(
              icon: const Icon(Icons.mail_outline),
              label: const Text('E-mail'),
              onPressed: () => _open(context, mailLink(email), email),
            ),
        ],
      );
}

/// Ouvre [uri] ; si aucune app ne convient, montre [value] à copier.
Future<void> _open(BuildContext context, Uri uri, String value) async {
  var opened = false;
  try {
    opened = await context.read<OpenLink>()(uri);
  } on PlatformException catch (e) {
    debugPrint('Lien non ouvert : ${e.code}');
  }
  if (opened || !context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Aucune application ne peut ouvrir ce lien'),
      content: SelectableText(value),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fermer'),
        ),
        FilledButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: value));
            Navigator.pop(context);
          },
          child: const Text('Copier'),
        ),
      ],
    ),
  );
}

class _PostCard extends StatelessWidget {
  const _PostCard(this.post, {this.onDelete});
  final Post post;
  final ValueChanged<Post>? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photos = post.photoPaths;
    final site = videoSite(post.videoUrl ?? '');
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (photos.isNotEmpty)
            SizedBox(
              height: 200,
              child: Row(children: [
                Expanded(flex: 2, child: _PhotoTile(photos, 0, radius: 0)),
                if (photos.length > 1) ...[
                  const SizedBox(width: 2),
                  Expanded(
                    child: _PhotoTile(photos, 1,
                        radius: 0, hidden: photos.length - 2),
                  ),
                ],
              ]),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Text(post.text),
          ),
          if (site != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.play_circle_outline),
                  label: Text('Voir la vidéo sur $site'),
                  onPressed: () =>
                      _open(context, Uri.parse(post.videoUrl!), post.videoUrl!),
                ),
              ),
            ),
          Row(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Publié ${shortDate(post.createdAt)}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
            if (onDelete != null)
              IconButton(
                tooltip: 'Supprimer cette activité',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => onDelete!(post),
              ),
          ]),
        ],
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile(this.paths, this.index,
      {this.radius = 12, this.width = 800, this.hidden = 0});
  final List<String> paths;
  final int index;
  final double radius;
  final int width;

  /// Nombre de photos suivantes, non montrées ici.
  final int hidden;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Agrandir la photo ${index + 1}',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(fit: StackFit.expand, children: [
            StoredPhoto(paths[index], width: width),
            if (hidden > 0)
              ColoredBox(
                color: Colors.black45,
                child: Center(
                  child: Text('+$hidden',
                      style:
                          const TextStyle(color: Colors.white, fontSize: 24)),
                ),
              ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => _PhotoViewer(paths, index)),
                ),
              ),
            ),
          ]),
        ),
      );
}

class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer(this.paths, this.index);
  final List<String> paths;
  final int index;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final _pages = PageController(initialPage: widget.index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
        ),
        body: PageView(
          controller: _pages,
          children: [
            for (final path in widget.paths)
              InteractiveViewer(
                maxScale: 4,
                child: StoredPhoto(path, width: 1600, fit: BoxFit.contain),
              ),
          ],
        ),
      );
}
