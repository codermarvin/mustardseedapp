import 'package:flutter_test/flutter_test.dart';
import 'package:mustard_seed/features/bible/domain/bible_resource_service.dart';

void main() {
  const service = BibleResourceService();

  group('BibleResourceService URL & Security Validation', () {
    test('maps all 66 Bible books to valid HTTPS WOL and jw.org URLs', () {
      expect(BibleResourceService.bookNumbers.length, 66);

      final gen1 = service.buildReadingUri(book: 'Genesis', chapter: 1);
      expect(gen1.toString(), 'https://wol.jw.org/en/wol/b/r1/lp-e/nwtsty/1/1');
      expect(BibleResourceService.isTrustedUri(gen1), isTrue);

      final rev22 = service.buildReadingUri(book: 'Revelation', chapter: 22);
      expect(
        rev22.toString(),
        'https://wol.jw.org/en/wol/b/r1/lp-e/nwtsty/66/22',
      );
      expect(BibleResourceService.isTrustedUri(rev22), isTrue);

      final audioUri = service.buildListeningUri(book: '1 Samuel', chapter: 3);
      expect(
        audioUri.toString(),
        'https://www.jw.org/en/library/bible/study-bible/books/1-samuel/3/',
      );
      expect(BibleResourceService.isTrustedUri(audioUri), isTrue);
    });

    test('rejects non-HTTPS and untrusted external hosts', () {
      expect(
        BibleResourceService.isTrustedUri(
          Uri.parse('http://wol.jw.org/en/wol/bibles/r1/lp-e'),
        ),
        isFalse,
      );
      expect(
        BibleResourceService.isTrustedUri(
          Uri.parse('https://evil.example.com/phishing'),
        ),
        isFalse,
      );
      expect(
        BibleResourceService.isTrustedUri(Uri.parse('javascript:alert(1)')),
        isFalse,
      );
      expect(
        BibleResourceService.isTrustedUri(Uri.parse('file:///etc/passwd')),
        isFalse,
      );
    });
  });
}
