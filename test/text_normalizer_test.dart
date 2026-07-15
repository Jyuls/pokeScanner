import 'package:flutter_test/flutter_test.dart';
import 'package:pokemon_ocr_app/core/text_normalizer.dart';

void main() {
  group('TextNormalizer', () {
    const normalizer = TextNormalizer();

    test('keeps original card text shape while fixing Pokemon OCR patterns', () {
      final input = [
        'Chariz5rd ex',
        'HP23O',
        '199 / 165',
        'SV-8',
        'WATE R',
        'L GHTNING',
      ].join('\n');

      expect(
        normalizer.normalize(input),
        [
          'CharizSrd ex',
          'HP 230',
          '199/165',
          'SV8',
          'WATER',
          'LIGHTNING',
        ].join('\n'),
      );
    });

    test('applies configurable rules before built-in cleanup', () {
      const custom = TextNormalizer(rules: {r'Chariz5rd': 'CharizSrd'});

      expect(custom.normalize('Chariz5rd ex'), 'CharizSrd ex');
    });

    test('fixes OCR letter mistakes inside collector numbers', () {
      expect(normalizer.normalize('Graveler\no68/159'), 'Graveler\n068/159');
    });

    test('fixes merged set and language code before collector number', () {
      expect(normalizer.normalize('SREN 057/142'), 'SCR EN 057/142');
    });
  });
}
