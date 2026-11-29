/// Counts visible characters: CJK has no spaces, so words would undercount.
int characterCountOf(String text) {
  var count = 0;
  for (final rune in text.runes) {
    if (rune == 0x0A || // \n
        rune == 0x0D || // \r
        rune == 0x20 || // space
        rune == 0x09 || // tab
        rune == 0x3000) {
      continue;
    }
    count++;
  }
  return count;
}
