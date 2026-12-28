import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/contact.dart';
import 'package:talents_local/main.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/models/review.dart';
import 'package:talents_local/models/moderation.dart';
import 'package:talents_local/screens/talent_card_screen.dart';
import 'package:talents_local/services/auth_service.dart';
import 'package:talents_local/services/favorites.dart';
import 'package:talents_local/services/moderation_service.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/share_text.dart';
import 'package:talents_local/theme.dart';
import 'package:talents_local/video_link.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/country_picker.dart';
import 'package:talents_local/widgets/moderation.dart';
import 'package:talents_local/widgets/publish_gate.dart';
import 'package:talents_local/widgets/profile_grid.dart';
import 'package:talents_local/widgets/report.dart';
import 'package:talents_local/widgets/reviews.dart';

/// Fiche publique d'un talent.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen(this.profile, {super.key});
  final Profile profile;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _profile =
      context.read<ProfileService>().profile(widget.profile.uid);
  late final _admin = context.read<AuthService>().isAdmin;
  late final Stream<Sanction?> _sanction = _admin
      ? context.read<ProfileService>().sanction(widget.profile.uid)
      : Stream.value(null);

  void _block() {
    final blocked = context.read<Blocked>();
    blocked.toggle(widget.profile.uid);
    showMessage(
        context,
        context
            .tr('Talent bloqué. Pour le revoir : menu, « Talents bloqués ».'));
    Navigator.pop(context);
  }

  // Suit la fiche : la note change dès qu'un avis est publié.
  @override
  Widget build(BuildContext context) => StreamBuilder<Profile?>(
        stream: _profile,
        builder: (context, snapshot) => StreamBuilder<Sanction?>(
          stream: _sanction,
          builder: (context, sanction) =>
              _page(context, snapshot.data ?? widget.profile, sanction.data),
        ),
      );

  Widget _page(BuildContext context, Profile profile, Sanction? sanction) =>
      Scaffold(
        appBar: AppBar(
          title: Text(profile.name, textDirection: directionOf(profile.name)),
          actions: [
            FavoriteButton(profile),
            IconButton(
              tooltip: context.tr('Partager cette fiche'),
              icon: const Icon(Icons.share_outlined),
              onPressed: () => chooseShare(context, profile),
            ),
            IconButton(
              tooltip: context.tr('Signaler cette fiche'),
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => reportContent(context, profile.uid),
            ),
            PopupMenuButton<VoidCallback>(
              tooltip: context.tr('Plus d\'options'),
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                if (!context.read<Blocked>().contains(profile.uid))
                  PopupMenuItem(
                    value: _block,
                    child: Text(context.tr('Bloquer ce talent')),
                  ),
                if (_admin) ...moderationItems(context, profile, sanction),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            if (sanction != null) SanctionTile(sanction),
            if (_admin)
              ProfileDetails(
                profile,
                onDeletePost: (post) => moderate(
                  context,
                  title: context.tr('Supprimer cette activité ?'),
                  action: (admin) => context
                      .read<ModerationService>()
                      .deletePost(admin, profile, post),
                ),
                onDeleteReview: (review) => moderate(
                  context,
                  title: context.tr('Supprimer cet avis ?'),
                  action: (admin) => context
                      .read<ModerationService>()
                      .deleteReview(admin, profile, review.authorUid),
                ),
              )
            else
              ProfileDetails(profile),
          ],
        ),
      );
}

/// Lien ou carte.
Future<void> chooseShare(BuildContext context, Profile profile) async {
  if (!profile.visible) {
    showMessage(
        context, context.tr('Affichez d\'abord votre fiche pour la partager.'));
    return;
  }
  final card = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.link),
            title: Text(context.tr('Envoyer le lien')),
            subtitle: Text(context.tr(
                'La fiche s\'ouvre dans un navigateur, même sans l\'application.')),
            onTap: () => Navigator.pop(context, false),
          ),
          ListTile(
            leading: const Icon(Icons.qr_code_2),
            title: Text(context.tr('Carte avec QR code')),
            subtitle: Text(context.tr('Une image à envoyer ou à imprimer.')),
            onTap: () => Navigator.pop(context, true),
          ),
        ]),
      ),
    ),
  );
  if (card == null || !context.mounted) return;
  if (card) {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => TalentCardScreen(profile)));
  } else {
    await shareProfile(context, profile);
  }
}

Future<void> shareProfile(BuildContext context, Profile profile,
    {Uint8List? image}) async {
  try {
    await context.read<ShareText>()(
        shareText(
            profile,
            profile.placeIn(
                context.regionName(profile.country, profile.province),
                context.countryName(profile.country)),
            context.tr),
        image: image);
  } catch (e) {
    debugPrint('Partage impossible : $e');
    if (context.mounted) {
      showMessage(context, context.tr('Partage impossible sur cet appareil.'));
    }
  }
}

/// Contenu d'une fiche. [actions] sert au propriétaire, [onDeleteReview] à
/// l'administrateur, [onDeletePost] aux deux.
class ProfileDetails extends StatefulWidget {
  const ProfileDetails(this.profile,
      {super.key,
      this.actions = const [],
      this.onDeletePost,
      this.onDeleteReview});
  final Profile profile;
  final List<Widget> actions;
  final ValueChanged<Post>? onDeletePost;
  final ValueChanged<Review>? onDeleteReview;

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
              Center(
                child: TalentName(profile,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall),
              ),
              Text('${profile.headline} · ${context.placeOf(profile)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
              if (profile.availability case final availability?)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Center(child: AvailabilityLabel(availability)),
                ),
              if (profile.ratingCount > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Center(child: RatingLabel(profile)),
                ),
              const SizedBox(height: 16),
              ContactButtons(profile),
              ...widget.actions,
              const SizedBox(height: 16),
              Text(profile.bio, textDirection: directionOf(profile.bio)),
              StreamBuilder<List<Post>>(
                stream: _posts,
                builder: (context, snapshot) => _activities(snapshot),
              ),
              ReviewsSection(profile, onDelete: widget.onDeleteReview),
            ],
          ),
        ),
      ],
    );
  }

  Widget _activities(AsyncSnapshot<List<Post>> snapshot) {
    if (snapshot.hasError) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text(context.tr('Impossible de charger les activités.')),
      );
    }
    final posts = snapshot.data ?? [];
    final photos = [for (final post in posts) ...post.photoPaths];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photos.isNotEmpty) ...[
          SectionTitle(context.tr('Photos')),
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
        if (posts.isNotEmpty) SectionTitle(context.tr('Activités')),
        for (final post in posts)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _PostCard(post, onDelete: widget.onDeletePost),
          ),
      ],
    );
  }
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
              onPressed: () => openLink(
                  context,
                  whatsappLink(
                      number,
                      context.tr(
                          'Bonjour, je vous ai trouvé sur Talents Locaux.')),
                  number),
            ),
          if (profile.phone case final number?)
            OutlinedButton.icon(
              icon: const Icon(Icons.call_outlined),
              label: Text(context.tr('Appeler')),
              onPressed: () => openLink(context, callLink(number), number),
            ),
          if (profile.email case final email?)
            OutlinedButton.icon(
              icon: const Icon(Icons.mail_outline),
              label: Text(context.tr('E-mail')),
              onPressed: () => openLink(context, mailLink(email), email),
            ),
        ],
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
    final preview = youtubePreview(post.videoUrl ?? '');
    void play() => openLink(context, Uri.parse(post.videoUrl!), post.videoUrl!);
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
            child: Text(post.text, textDirection: directionOf(post.text)),
          ),
          if (preview != null) _VideoPreview(preview, onTap: play),
          if (site != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.play_circle_outline),
                  label: Text(context.tr('Voir la vidéo sur {}', [site])),
                  onPressed: play,
                ),
              ),
            ),
          Row(children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  context.tr('Publié {}', [shortDate(context, post.createdAt)]),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ),
            if (onDelete != null)
              IconButton(
                tooltip: context.tr('Supprimer cette activité'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => onDelete!(post),
              ),
          ]),
        ],
      ),
    );
  }
}

/// Image d'une vidéo YouTube. Le bouton du dessous dit la même chose.
class _VideoPreview extends StatelessWidget {
  const _VideoPreview(this.url, {required this.onTap});
  final String url;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Image.network(
          url,
          cacheWidth: 800,
          // Vidéo privée ou pas de réseau : le bouton suffit.
          errorBuilder: (_, error, stack) => const SizedBox.shrink(),
          frameBuilder: (_, image, frame, sync) => Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: ColoredBox(
                  color: Colors.black,
                  child: Stack(fit: StackFit.expand, children: [
                    FittedBox(
                        fit: BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: image),
                    const Icon(Icons.play_circle_fill,
                        size: 64, color: Colors.white),
                    Material(
                      type: MaterialType.transparency,
                      child: InkWell(onTap: onTap),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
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
        label: context.tr('Agrandir la photo {}', [index + 1]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Stack(fit: StackFit.expand, children: [
            StoredPhoto(paths[index], width: width),
            if (hidden > 0)
              ColoredBox(
                color: Colors.black45,
                child: Center(
                  child: Text('+$hidden',
                      textDirection: TextDirection.ltr,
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
