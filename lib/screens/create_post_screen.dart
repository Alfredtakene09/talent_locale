import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/main.dart' show AskReview;
import 'package:talents_local/models/post.dart';
import 'package:talents_local/services/profile_service.dart';
import 'package:talents_local/video_link.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/forms.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key, required this.uid});
  final String uid;

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _text = TextEditingController();
  final _video = TextEditingController();
  final _photos = <Uint8List>[];
  late final _id = context.read<ProfileService>().newId();
  bool _busy = false;
  int _sent = 0;

  @override
  void dispose() {
    _text.dispose();
    _video.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final photos = await pickPhotos(context, maxPostPhotos - _photos.length);
    if (mounted) setState(() => _photos.addAll(photos));
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _busy = true;
      _sent = 0;
    });
    final video = _video.text.trim();
    final askReview = context.read<AskReview>();
    try {
      await context.read<ProfileService>().addPost(
        widget.uid,
        id: _id,
        text: _text.text.trim(),
        photos: List.of(_photos),
        videoUrl: video.isEmpty ? null : video,
        onPhotoSent: (sent) {
          if (mounted) setState(() => _sent = sent);
        },
      );
      if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
      await askReview();
    } catch (e) {
      debugPrint('Activité non publiée : $e');
      if (mounted) {
        showMessage(
            context,
            context.tr(
                'Activité non publiée. Vérifiez votre connexion, puis réessayez.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormPage(
      title: context.tr('Publier une activité'),
      formKey: _formKey,
      children: [
        TextFormField(
          controller: _text,
          decoration: InputDecoration(
            labelText: context.tr('Votre activité'),
            hintText: context.tr('Nouvelle création, événement, réalisation…'),
            alignLabelWithHint: true,
          ),
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          validator: textLength(context, 3, 1000),
        ),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (index, photo) in _photos.indexed)
            Stack(alignment: AlignmentDirectional.topEnd, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(photo,
                    width: 96, height: 96, cacheWidth: 288, fit: BoxFit.cover),
              ),
              IconButton.filledTonal(
                tooltip: context.tr('Retirer la photo {}', [index + 1]),
                icon: const Icon(Icons.close, size: 18),
                onPressed: _busy
                    ? null
                    : () => setState(() => _photos.removeAt(index)),
              ),
            ]),
        ]),
        if (_photos.length < maxPostPhotos)
          OutlinedButton.icon(
            onPressed: _busy ? null : _addPhotos,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(context.tr(
                'Ajouter des photos ({}/{})', [_photos.length, maxPostPhotos])),
          ),
        TextFormField(
          controller: _video,
          decoration: InputDecoration(
            labelText: context.tr('Lien vidéo (facultatif)'),
            hintText: 'https://…',
            helperText: context.tr('YouTube, TikTok, Facebook ou Instagram'),
            prefixIcon: Icon(Icons.play_circle_outline),
          ),
          keyboardType: TextInputType.url,
          textDirection: TextDirection.ltr,
          validator: (value) {
            final url = (value ?? '').trim();
            return url.isEmpty || url.length <= 500 && videoSite(url) != null
                ? null
                : context
                    .tr('Collez un lien https de YouTube, TikTok, Facebook '
                        'ou Instagram');
          },
        ),
        SubmitButton(
          label: context.tr('Publier'),
          busy: _busy,
          progress: _sent < _photos.length
              ? context.tr(
                  'Envoi de la photo {} sur {}…', [_sent + 1, _photos.length])
              : context.tr('Publication…'),
          onPressed: _submit,
        ),
      ],
    );
  }
}
