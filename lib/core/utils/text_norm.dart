/// Normalisation used for the `plain_text_norm` search column (PRD §9.5).
///
/// Deliberately dependency-free: NFKC-alike folding implemented for the cases
/// that matter in CJK text (full-width ASCII → half-width, case folding,
/// zero-width removal, whitespace collapse). Both the writer and the query use
/// this one function, so recall cannot drift between them.
String normalizeForSearch(String input) {
  final buffer = StringBuffer();
  var lastWasSpace = false;

  for (final rune in input.runes) {
    // Zero-width and formatting characters that would silently break matching.
    if (_isZeroWidth(rune)) {
      continue;
    }
    var char = String.fromCharCode(rune);
    char = _foldFullWidth(char);
    final lower = char.toLowerCase();

    if (lower.trim().isEmpty) {
      if (!lastWasSpace && buffer.isNotEmpty) {
        buffer.write(' ');
        lastWasSpace = true;
      }
      continue;
    }
    lastWasSpace = false;
    buffer.write(lower);
  }

  return buffer.toString().trim();
}

bool _isZeroWidth(int rune) {
  return rune == 0x200B ||
      rune == 0x200C ||
      rune == 0x200D ||
      rune == 0xFEFF ||
      rune == 0x00AD ||
      rune == 0x2060;
}

String _foldFullWidth(String char) {
  final code = char.runes.first;
  // Full-width ASCII block U+FF01..U+FF5E maps onto U+0021..U+007E.
  if (code >= 0xFF01 && code <= 0xFF5E) {
    return String.fromCharCode(code - 0xFEE0);
  }
  switch (code) {
    case 0x3000: // ideographic space
      return ' ';
    case 0xFF5E:
      return '~';
    default:
      return char;
  }
}

/// Splits a raw query into AND-ed normalized terms.
List<String> searchTerms(String query) {
  final normalized = normalizeForSearch(query);
  if (normalized.isEmpty) {
    return const <String>[];
  }
  return normalized.split(' ').where((term) => term.isNotEmpty).toList();
}
