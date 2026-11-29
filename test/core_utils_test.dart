import 'package:flutter_test/flutter_test.dart';
import 'package:pagelog/core/utils/local_date.dart';
import 'package:pagelog/core/utils/text_norm.dart';

void main() {
  group('LocalDate', () {
    test('round-trips through ISO strings', () {
      const date = LocalDate(2026, 11, 27);
      expect(date.toIso(), '2026-11-27');
      expect(LocalDate.parse(date.toIso()), date);
    });

    test('compares by day only', () {
      final early = LocalDate.parse('2026-01-02');
      final late = LocalDate.parse('2026-02-01');
      expect(early.compareTo(late), lessThan(0));
      expect(early.isSameDay(const LocalDate(2026, 1, 2)), isTrue);
    });

    test('month arithmetic crosses year boundaries', () {
      final start = monthStart(const LocalDate(2026, 1, 15), -1);
      expect(start, const LocalDate(2025, 12, 1));
      final forward = monthStart(const LocalDate(2026, 12, 1), 1);
      expect(forward, const LocalDate(2027, 1, 1));
    });

    test('corrupt stored values fall back instead of throwing', () {
      expect(LocalDate.parseOrEpoch('not-a-date'), const LocalDate(1970, 1, 1));
    });
  });

  group('search normalization', () {
    test('folds case, width and whitespace', () {
      expect(normalizeForSearch('  Ｈｅｌｌｏ　 World '), 'hello world');
    });

    test('keeps CJK sequences intact', () {
      expect(normalizeForSearch('今天 咖啡'), '今天 咖啡');
    });

    test('strips zero-width characters', () {
      expect(normalizeForSearch('咖\u200B啡'), '咖啡');
    });

    test('splits queries into AND terms', () {
      expect(searchTerms('iPhone 拍照'), <String>['iphone', '拍照']);
      expect(searchTerms('   '), isEmpty);
    });
  });
}
