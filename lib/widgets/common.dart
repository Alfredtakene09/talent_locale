import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:talents_local/language.dart';
import 'package:talents_local/main.dart' show OpenLink;
import 'package:talents_local/models/profile.dart';
import 'package:talents_local/services/photos.dart';

void showMessage(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

Future<bool> confirm(BuildContext context, String title, String body,
    {required String action}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.tr('Annuler')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// « aujourd'hui », « il y a 3 jours », puis la date.
String shortDate(BuildContext context, DateTime date) {
  final now = DateTime.now();
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(date.year, date.month, date.day))
      .inDays;
  String two(int n) => '$n'.padLeft(2, '0');
  return switch (days) {
    <= 0 => context.tr('aujourd\'hui'),
    1 => context.tr('hier'),
    2 => context.tr('il y a 2 jours'),
    < 7 => context.tr('il y a {} jours', [days]),
    _ =>
      context.tr('le {}', ['${two(date.day)}/${two(date.month)}/${date.year}']),
  };
}

/// Ouvre [uri] ; si aucune app ne convient, montre [value] à copier.
Future<void> openLink(BuildContext context, Uri uri, String value) async {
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
      title: Text(context.tr('Aucune application ne peut ouvrir ce lien')),
      content: SelectableText(value, textDirection: TextDirection.ltr),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Fermer')),
        ),
        FilledButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: value));
            Navigator.pop(context);
          },
          child: Text(context.tr('Copier')),
        ),
      ],
    ),
  );
}

/// Sens de lecture d'un texte écrit par un talent ou un client.
TextDirection directionOf(String text) {
  final letter = RegExp(r'\p{L}', unicode: true).stringMatch(text);
  return letter != null &&
          RegExp('[\u0590-\u08FF\uFB1D-\uFEFC]').hasMatch(letter)
      ? TextDirection.rtl
      : TextDirection.ltr;
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.text,
    this.action,
  });
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}

/// Une photo envoyée par un talent.
class StoredPhoto extends StatelessWidget {
  const StoredPhoto(this.path,
      {super.key, this.width = 800, this.fit = BoxFit.cover});
  final String path;
  final int width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image(
        image: context.read<Photos>().image(path, width: width),
        fit: fit,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest),
        errorBuilder: (context, error, stack) => Center(
          child: Icon(Icons.broken_image_outlined,
              semanticLabel: context.tr('Photo indisponible')),
        ),
      );
}

/// Photo du talent, ou ses initiales sur une couleur qui lui reste propre.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto(this.profile, {super.key, this.fontSize = 36});
  final Profile profile;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    if (profile.photoPath case final path?) {
      return Semantics(
        label: context.tr('Photo de {}', [profile.name]),
        child: StoredPhoto(path),
      );
    }
    final hue = profile.name.runes.fold(0, (a, b) => (a * 31 + b) % 360);
    final dark = Theme.of(context).brightness == Brightness.dark;
    Color tone(double light) =>
        HSLColor.fromAHSL(1, hue.toDouble(), 0.45, light).toColor();
    return ColoredBox(
      color: tone(dark ? 0.25 : 0.88),
      child: Center(
        child: ExcludeSemantics(
          child: Text(
            profile.initials,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: tone(dark ? 0.85 : 0.25),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nom d'un talent, suivi du badge s'il a été contrôlé.
class TalentName extends StatelessWidget {
  const TalentName(this.profile,
      {super.key, this.style, this.maxLines, this.textAlign});
  final Profile profile;
  final TextStyle? style;
  final int? maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final name = Text(
      profile.name,
      textDirection: directionOf(profile.name),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: style,
    );
    if (!profile.verified) return name;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: name),
        const SizedBox(width: 4),
        Tooltip(
          message: context.tr('Vérifié par Fredev'),
          child: Icon(Icons.verified,
              size: (style?.fontSize ?? 14) * 1.15,
              color: Theme.of(context).colorScheme.primary),
        ),
      ],
    );
  }
}

String availabilityName(BuildContext context, Availability availability) =>
    switch (availability) {
      Availability.available => context.tr('Disponible'),
      Availability.busy => context.tr('Occupé'),
      Availability.away => context.tr('En congé'),
    };

/// Point de couleur et texte : la couleur seule ne suffit pas.
class AvailabilityLabel extends StatelessWidget {
  const AvailabilityLabel(this.availability, {super.key, this.color});
  final Availability availability;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle,
              size: 10,
              color: switch (availability) {
                Availability.available => const Color(0xFF2E9E4F),
                Availability.busy => const Color(0xFFE08A00),
                Availability.away => const Color(0xFF8A8A8A),
              }),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              availabilityName(context, availability),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: color),
            ),
          ),
        ],
      );
}
