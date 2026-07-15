class TextNormalizer {
  const TextNormalizer({this.rules = const {}});

  final Map<String, String> rules;

  String normalize(String input) {
    if (input.trim().isEmpty) return '';

    var text = input.replaceAll(
      RegExp(r'[\u0000\u200B\u200C\u200D\uFEFF]'),
      '',
    );
    text = text.replaceAll(RegExp(r'[\t\r\f\v]+'), ' ');
    text = text.replaceAll(RegExp(r'\s+'), ' ');

    final replacements = <RegExp, String>{
      RegExp(r'\bsv(?:\s*[- ]?\s*)?8\b', caseSensitive: false): 'SV8',
      RegExp(r'\bsvb\b', caseSensitive: false): 'SV8',
      RegExp(r'\bsv(?:\s*[- ]?\s*)?\d+\b', caseSensitive: false): 'SV8',
      RegExp(r'\bhp\s*(\d+)[oO]\b', caseSensitive: false): 'HP \$1',
      RegExp(r'\bwater\b', caseSensitive: false): 'WATER',
      RegExp(r'\bfire\b', caseSensitive: false): 'FIRE',
      RegExp(r'\blightning\b', caseSensitive: false): 'LIGHTNING',
      RegExp(r'\bgrass\b', caseSensitive: false): 'GRASS',
      RegExp(r'\bpsychic\b', caseSensitive: false): 'PSYCHIC',
      RegExp(r'\bdragon\b', caseSensitive: false): 'DRAGON',
      RegExp(r'\bmetal\b', caseSensitive: false): 'METAL',
      RegExp(r'\bdarkness\b', caseSensitive: false): 'DARKNESS',
      RegExp(r'\bfairy\b', caseSensitive: false): 'FAIRY',
      RegExp(r'\bcolorless\b', caseSensitive: false): 'COLORLESS',
    };

    for (final entry in replacements.entries) {
      text = text.replaceAll(entry.key, entry.value);
    }

    text = text.replaceAll(RegExp(r'([A-Za-z])\1{2,}'), r'$1');
    text = text.replaceAll(RegExp(r'\s+/\s+'), '/');
    text = text.replaceAll(RegExp(r'\b([A-Z])\s+([A-Z])\b'), r'$1$2');
    text = text.replaceAll(RegExp(r'\s{2,}'), ' ');

    return text.trim();
  }

  String normalizeWithRules(String input) {
    var text = input;
    for (final entry in rules.entries) {
      text = text.replaceAll(RegExp(entry.key), entry.value);
    }
    return normalize(text);
  }
}
