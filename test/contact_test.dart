import 'package:flutter_test/flutter_test.dart';
import 'package:talents_local/contact.dart';
import 'package:talents_local/video_link.dart';

void main() {
  test('numéro : +235 ajouté aux numéros locaux, international gardé', () {
    for (final input in [
      '66 00 00 00',
      '66-00-00-00',
      '+235 66 00 00 00',
      '0023566000000',
      '23566000000',
    ]) {
      expect(internationalNumber(input, 'TD'), '+23566000000', reason: input);
    }
    expect(internationalNumber('+33 6 12 34 56 78', 'TD'), '+33612345678');
  });

  test('numéro local complété selon le pays', () {
    for (final (country, input, number) in [
      ('FR', '06 12 34 56 78', '+33612345678'),
      ('FR', '33612345678', '+33612345678'),
      ('CI', '07 12 34 56 78', '+2250712345678'),
      ('GA', '06 03 12 34', '+24106031234'),
      ('DE', '0151 23456789', '+4915123456789'),
      ('IN', '9198765432', '+919198765432'),
      ('IN', '919876543210', '+919876543210'),
      ('US', '(212) 555-0123', '+12125550123'),
      ('US', '1 212 555 0123', '+12125550123'),
    ]) {
      expect(internationalNumber(input, country), number,
          reason: '$country $input');
    }
  });

  test('numéro inutilisable refusé', () {
    for (final input in ['', '660000', 'abc', '+1234567890123456']) {
      expect(internationalNumber(input, 'TD'), isNull, reason: input);
    }
  });

  test('liens de contact', () {
    final whatsapp = whatsappLink(
        '+23566000000', 'Bonjour, je vous ai trouvé sur Talents Locaux.');
    expect(whatsapp.host, 'wa.me');
    expect(whatsapp.path, '/23566000000');
    expect(whatsapp.queryParameters['text'], contains('Talents Locaux'));
    expect(callLink('+23566000000').toString(), 'tel:+23566000000');
    expect(mailLink('awa@example.com').toString(),
        startsWith('mailto:awa@example.com?subject=Talents%20Locaux'));
  });

  test('liens vidéo acceptés', () {
    const links = {
      'https://www.youtube.com/watch?v=abc': 'YouTube',
      'https://youtu.be/abc': 'YouTube',
      'https://m.youtube.com/shorts/abc': 'YouTube',
      'https://vm.tiktok.com/abc/': 'TikTok',
      'https://www.tiktok.com/@awa/video/1': 'TikTok',
      'https://fb.watch/abc/': 'Facebook',
      'https://www.facebook.com/reel/1': 'Facebook',
      'https://www.instagram.com/reel/abc/': 'Instagram',
    };
    links.forEach((url, site) => expect(videoSite(url), site, reason: url));
  });

  test('liens vidéo trompeurs ou inconnus refusés', () {
    for (final url in [
      '',
      'http://youtube.com/watch?v=abc',
      'https://youtube.com',
      'https://youtube.com.evil.td/abc',
      'https://youtube.com@evil.td/abc',
      'https://evil.td/youtube.com/abc',
      'https://notyoutube.com/abc',
      'https://youtube.com/a b',
      'javascript:alert(1)',
    ]) {
      expect(videoSite(url), isNull, reason: url);
    }
  });
}
