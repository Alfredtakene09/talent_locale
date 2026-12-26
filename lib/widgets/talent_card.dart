import 'package:flutter/material.dart';
import 'package:talents_local/models/talent.dart';

class TalentCard extends StatelessWidget {
  final Talent talent;
  final VoidCallback onTap;

  const TalentCard({super.key, required this.talent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                talent.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                talent.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: talent.categories.map((category) {
                  return Chip(
                    label: Text(category),
                    backgroundColor:
                        Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16),
                  const SizedBox(width: 4),
                  Text(talent.location),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Disponible: ${talent.isAvailable ? 'Oui' : 'Non'}',
                    style: TextStyle(
                      color: talent.isAvailable ? Colors.green : Colors.red,
                    ),
                  ),
                  TextButton(
                    onPressed: onTap,
                    child: const Text('Voir plus'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
