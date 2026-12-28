import 'package:flutter/material.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/post.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/video_link.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/like_button.dart';

/// Une activité, dans la fiche de son auteur ou dans le fil.
class PostCard extends StatelessWidget {
  const PostCard(this.profile, this.post,
      {super.key, this.onDelete, this.header});
  final Profile profile;
  final Post post;

  /// Dans le fil : de qui vient l'activité.
  final Widget? header;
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
          if (header != null) header!,
          if (photos.isNotEmpty)
            SizedBox(
              height: 200,
              child: Row(children: [
                Expanded(flex: 2, child: PhotoTile(photos, 0, radius: 0)),
                if (photos.length > 1) ...[
                  const SizedBox(width: 2),
                  Expanded(
                    child: PhotoTile(photos, 1,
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
            LikeButton(profile.uid, post),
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

class PhotoTile extends StatelessWidget {
  const PhotoTile(this.paths, this.index,
      {super.key, this.radius = 12, this.width = 800, this.hidden = 0});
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
