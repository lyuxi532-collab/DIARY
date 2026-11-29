import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pagelog/core/storage/markdown_codec.dart';

void main() {
  test('Markdown round-trips headings, emphasis, lists, todos and links', () {
    const markdown = '# Title\n\n'
        '**bold** and *italic* and [site](https://example.com)\n'
        '- [ ] task\n'
        '1. first\n'
        '> quote\n';
    final parsed = markdownToDelta(markdown);
    final exported = deltaToMarkdown(parsed.contentDelta);

    expect(exported, contains('# Title'));
    expect(exported, contains('**bold**'));
    expect(exported, contains('*italic*'));
    expect(exported, contains('[site](https://example.com)'));
    expect(exported, contains('- [ ] task'));
    expect(exported, contains('1. first'));
    expect(exported, contains('> quote'));
  });

  test('images and dividers survive export and import', () {
    final parsed = markdownToDelta('---\n\n![image](attachments/a.jpg)\n');
    final exported = deltaToMarkdown(
      parsed.contentDelta,
      imageResolver: (id) => 'attachments/$id.jpg',
    );

    expect(parsed.imageSrcs, ['attachments/a.jpg']);
    expect(exported, contains('---'));
    expect(exported, contains('![image](attachments/attachments/a.jpg.jpg)'));
    expect(jsonDecode(parsed.contentDelta), isA<List<Object?>>());
  });

  test('invalid stored JSON exports safely as empty Markdown', () {
    expect(deltaToMarkdown('not-json'), isEmpty);
  });
}
