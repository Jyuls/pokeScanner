class TextNormalizer {
  const TextNormalizer({
    this.rules = const {},
    this.characterCorrections = defaultCharacterCorrections,
    this.energyWords = defaultEnergyWords,
    this.energyAliases = defaultEnergyAliases,
  });

  static const defaultCharacterCorrections = <String, String>{
    '|': 'I',
    'rn': 'm',
    'vv': 'w',
    'cl': 'd',
  };

  static const defaultEnergyWords = <String>[
    'FIRE',
    'WATER',
    'LIGHTNING',
    'GRASS',
    'PSYCHIC',
    'FIGHTING',
    'DARKNESS',
    'METAL',
    'DRAGON',
    'FAIRY',
    'COLORLESS',
  ];

  static const defaultEnergyAliases = <String, String>{
    r'\bL\s*GHTNING\b': 'LIGHTNING',
    r'\bL\s*I\s*GHTNING\b': 'LIGHTNING',
    r'\bWATE\s*R\b': 'WATER',
  };

  final Map<String, String> rules;
  final Map<String, String> characterCorrections;
  final List<String> energyWords;
  final Map<String, String> energyAliases;

  String normalize(String input) {
    if (input.trim().isEmpty) return '';

    var text = _removeInvisibleCharacters(input);
    text = _normalizeLineWhitespace(text);
    text = _applyConfiguredRules(text);
    text = _applyCharacterCorrections(text);
    text = _normalizePokemonSetCodes(text);
    text = _normalizeSetLanguageCodes(text);
    text = _normalizeCollectorNumbers(text);
    text = _normalizeHp(text);
    text = _normalizeEnergyWords(text);
    text = _normalizeLikelyWords(text);
    text = _collapseRepeatedCharacters(text);
    text = _removeBrokenLineBreaks(text);
    text = text.replaceAll(RegExp(r'[ \t]{2,}'), ' ');

    return text.trim();
  }

  String _removeInvisibleCharacters(String text) {
    return text.replaceAll(RegExp(r'[\u0000\u200B\u200C\u200D\uFEFF]'), '');
  }

  String _normalizeLineWhitespace(String text) {
    return text
        .replaceAll(RegExp(r'[\t\f\v]+'), ' ')
        .replaceAll(RegExp(r'\r\n?'), '\n')
        .replaceAll(RegExp(r' *\n *'), '\n');
  }

  String _applyConfiguredRules(String text) {
    var normalized = text;
    for (final entry in rules.entries) {
      normalized = normalized.replaceAll(RegExp(entry.key), entry.value);
    }
    return normalized;
  }

  String _applyCharacterCorrections(String text) {
    var normalized = text;
    for (final entry in characterCorrections.entries) {
      normalized = normalized.replaceAll(entry.key, entry.value);
    }
    return normalized;
  }

  String _normalizePokemonSetCodes(String text) {
    return text
        .replaceAll(RegExp(r'\bSV\s*[- ]?\s*8\b', caseSensitive: false), 'SV8')
        .replaceAll(RegExp(r'\bSVB\b', caseSensitive: false), 'SV8');
  }

  String _normalizeSetLanguageCodes(String text) {
    return text.replaceAllMapped(
      RegExp(
        r'\bS\s*R\s*E\s*N\b(?=\s+[0-9OoIl|S]{1,3}\s*/)',
        caseSensitive: false,
      ),
      (_) => 'SCR EN',
    );
  }

  String _normalizeCollectorNumbers(String text) {
    return text.replaceAllMapped(
      RegExp(r'\b([0-9OoIl|S]{1,3})\s*/\s*([0-9OoIl|S]{1,3})\b'),
      (match) {
        final first = _normalizeNumericOcr(match.group(1)!);
        final second = _normalizeNumericOcr(match.group(2)!);
        return '$first/$second';
      },
    );
  }

  String _normalizeNumericOcr(String value) {
    return value
        .replaceAll(RegExp(r'[Oo]'), '0')
        .replaceAll(RegExp(r'[Il|]'), '1')
        .replaceAll('S', '5');
  }

  String _normalizeHp(String text) {
    return text.replaceAllMapped(
      RegExp(r'\bHP\s*([0-9OoIl|S]{1,3})\b', caseSensitive: false),
      (match) {
        final value = _normalizeNumericOcr(match.group(1)!);
        return 'HP $value';
      },
    );
  }

  String _normalizeEnergyWords(String text) {
    var normalized = text;
    for (final entry in energyAliases.entries) {
      normalized = normalized.replaceAll(
        RegExp(entry.key, caseSensitive: false),
        entry.value,
      );
    }

    for (final word in energyWords) {
      final loosePattern = word.split('').join(r'\s*');
      normalized = normalized.replaceAll(
        RegExp(r'\b' + loosePattern + r'\b', caseSensitive: false),
        word,
      );
    }
    return normalized;
  }

  String _normalizeLikelyWords(String text) {
    return text.replaceAllMapped(
      RegExp(r'\b(?=[A-Za-z0-9]*[A-Za-z])(?=[A-Za-z0-9]*[0-9])[A-Za-z0-9]+\b'),
      (match) {
        final value = match.group(0)!;
        if (RegExp(r'^SV[0-9]+$', caseSensitive: false).hasMatch(value)) {
          return value.toUpperCase();
        }
        return value
            .replaceAll('5', 'S')
            .replaceAll('0', 'O')
            .replaceAll('1', 'I')
            .replaceAll('8', 'B')
            .replaceAll('6', 'G')
            .replaceAll('2', 'Z');
      },
    );
  }

  String _collapseRepeatedCharacters(String text) {
    return text.replaceAllMapped(RegExp(r'([A-Za-z])\1{2,}'), (match) {
      return match.group(1)!;
    });
  }

  String _removeBrokenLineBreaks(String text) {
    return text.replaceAllMapped(
      RegExp(r'([a-z])\n([a-z])'),
      (match) => '${match.group(1)} ${match.group(2)}',
    );
  }
}
