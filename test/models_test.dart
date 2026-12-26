import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/models/conversation.dart';
import 'package:talents_local/models/message.dart';
import 'package:talents_local/models/talent.dart';

Talent talent(String category, String city) => Talent(
      id: city,
      userId: 'a',
      title: 'T',
      description: 'D',
      categories: [category],
      location: city,
      createdAt: DateTime(2026),
    );

void main() {
  test('filtre catégorie et ville', () {
    final all = [talent('Musique', 'Cotonou'), talent('Danse', 'Porto-Novo')];
    expect(filterTalents(all), all);
    expect(filterTalents(all, category: 'Danse').single.id, 'Porto-Novo');
    expect(filterTalents(all, city: ' coto ').single.id, 'Cotonou');
    expect(filterTalents(all, category: 'Danse', city: 'coto'), isEmpty);
  });

  test('une date serveur en attente vaut maintenant', () {
    final before = DateTime.now();
    final dates = [
      Message.fromMap({'text': 'x', 'timestamp': null}).timestamp,
      Talent.fromMap({'createdAt': null}).createdAt,
      Conversation.fromMap({
        'participants': ['a', 'b'],
        'updatedAt': null,
      }, 'a')
          .updatedAt,
    ];
    for (final d in dates) {
      expect(d.isBefore(before), isFalse);
    }
  });

  test('conversation : trouve l\'interlocuteur', () {
    final c = Conversation.fromMap({
      'participants': ['a', 'b'],
      'lastMessage': 'Salut',
    }, 'b');
    expect(c.otherUserId, 'a');
    expect(c.lastMessage, 'Salut');
  });
}
