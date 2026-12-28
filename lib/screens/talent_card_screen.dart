import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/screens/profile_screen.dart';
import 'package:talents_local/share_text.dart';
import 'package:talents_local/theme.dart';
import 'package:talents_local/widgets/common.dart';
import 'package:talents_local/widgets/country_picker.dart';

/// Carte d'un talent, envoyée comme image.
class TalentCardScreen extends StatefulWidget {
  const TalentCardScreen(this.profile, {super.key});
  final Profile profile;

  @override
  State<TalentCardScreen> createState() => _TalentCardScreenState();
}

class _TalentCardScreenState extends State<TalentCardScreen> {
  final _card = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      final boundary =
          _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // 1280 points de large : net sur une feuille imprimée.
      final image = await boundary.toImage(pixelRatio: 4);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (!mounted) return;
      await shareProfile(context, widget.profile,
          image: png!.buffer.asUint8List());
    } catch (e) {
      debugPrint('Carte impossible : $e');
      if (mounted) {
        showMessage(
            context, context.tr('Partage impossible sur cet appareil.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('Carte avec QR code'))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: RepaintBoundary(
              key: _card,
              child: Theme(
                data: appTheme(Brightness.light),
                // Une image a sa propre taille de texte.
                child: MediaQuery.withNoTextScaling(
                    child: _TalentCard(widget.profile)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : _share,
            icon: const Icon(Icons.share_outlined),
            label: Text(context.tr('Partager la carte')),
          ),
        ]),
      );
}

class _TalentCard extends StatelessWidget {
  const _TalentCard(this.profile);
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    const white = TextStyle(color: Colors.white);
    final text = Theme.of(context).textTheme;
    return Material(
      color: brandColor,
      child: SizedBox(
        width: 320,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Image.asset('assets/logo.png', width: 32, height: 32),
              const SizedBox(width: 8),
              const Text('TALENTS LOCAUX',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 16),
            Container(
              width: 104,
              height: 104,
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
              child: ClipOval(child: ProfilePhoto(profile, fontSize: 34)),
            ),
            const SizedBox(height: 12),
            Text(profile.name,
                textDirection: directionOf(profile.name),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleLarge?.merge(white)),
            Text(profile.headline,
                textDirection: directionOf(profile.headline),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.titleMedium?.merge(white)),
            Text(context.placeOf(profile),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium?.merge(white)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: QrImageView(
                data: profileLink(profile.uid),
                size: 168,
                padding: EdgeInsets.zero,
                semanticsLabel: context.tr('QR code de la fiche'),
              ),
            ),
            const SizedBox(height: 12),
            Text(context.tr('Scannez pour voir ma fiche'), style: white),
          ]),
        ),
      ),
    );
  }
}
