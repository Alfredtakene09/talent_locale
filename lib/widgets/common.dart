import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
          child: const Text('Annuler'),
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
String shortDate(DateTime date) {
  final now = DateTime.now();
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(date.year, date.month, date.day))
      .inDays;
  String two(int n) => '$n'.padLeft(2, '0');
  return switch (days) {
    <= 0 => 'aujourd\'hui',
    1 => 'hier',
    < 7 => 'il y a $days jours',
    _ => 'le ${two(date.day)}/${two(date.month)}/${date.year}',
  };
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
        errorBuilder: (context, error, stack) => const Center(
          child: Icon(Icons.broken_image_outlined,
              semanticLabel: 'Photo indisponible'),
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
        label: 'Photo de ${profile.name}',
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
