import 'dart:convert';

/// Delta ↔ Markdown codec (FR-023 / FR-028).

const String imageEmbedType = 'journal_image';
const String dividerEmbedType = 'journal_divider';

/// Renders a stored Delta as Markdown. [imageResolver] maps an attachment id
/// to a relative path like `attachments/<id>.jpg`.
String deltaToMarkdown(
  String contentDelta, {
  String Function(String attachmentId)? imageResolver,
}) {
  final List<Object?> ops;
  try {
    ops = jsonDecode(contentDelta) as List<Object?>;
  } catch (_) {
    return '';
  }

  final lines = <String>[];
  var buffer = StringBuffer();
  var orderedIndex = 0;

  void emitLine(Map<String, Object?>? blockAttributes) {
    final text = buffer.toString();
    buffer = StringBuffer();
    final attrs = blockAttributes ?? const <String, Object?>{};
    final header = attrs['header'];
    final list = attrs['list'];
    final quote = attrs['blockquote'] == true;
    if (header is int && header >= 1 && header <= 3) {
      orderedIndex = 0;
      lines.add('${'#' * header} $text');
      return;
    }
    if (list == 'ordered') {
      orderedIndex++;
      lines.add('$orderedIndex. $text');
      return;
    }
    orderedIndex = 0;
    if (list == 'checked') {
      lines.add('- [x] $text');
      return;
    }
    if (list == 'unchecked') {
      lines.add('- [ ] $text');
      return;
    }
    if (list == 'bullet') {
      lines.add('- $text');
      return;
    }
    if (quote) {
      lines.add('> $text');
      return;
    }
    lines.add(text);
  }

  for (final raw in ops) {
    if (raw is! Map<String, Object?>) {
      continue;
    }
    final insert = raw['insert'];
    final attributes =
        raw['attributes'] as Map<String, Object?>? ?? const <String, Object?>{};
    if (insert is Map<String, Object?>) {
      if (buffer.isNotEmpty) {
        emitLine(null);
      }
      orderedIndex = 0;
      if (insert.containsKey(dividerEmbedType)) {
        lines.add('---');
      } else if (insert[imageEmbedType] case final String id) {
        final path = imageResolver?.call(id) ?? id;
        lines.add('![image]($path)');
      }
      lines.add('');
      continue;
    }
    if (insert is! String) {
      continue;
    }
    final parts = insert.split('\n');
    for (var i = 0; i < parts.length; i++) {
      buffer.write(_inline(parts[i], attributes));
      if (i < parts.length - 1) {
        emitLine(attributes);
      }
    }
  }
  if (buffer.isNotEmpty) {
    emitLine(null);
  }
  while (lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }
  return '${lines.join('\n')}\n';
}

String _inline(String text, Map<String, Object?> attributes) {
  if (text.isEmpty) {
    return text;
  }
  var result = text;
  if (attributes['code'] == true) {
    result = '`$result`';
  }
  if (attributes['bold'] == true) {
    result = '**$result**';
  }
  if (attributes['italic'] == true) {
    result = '*$result*';
  }
  if (attributes['underline'] == true) {
    result = '<u>$result</u>';
  }
  if (attributes['strike'] == true) {
    result = '~~$result~~';
  }
  if (attributes['link'] case final String url) {
    result = '[$result]($url)';
  }
  return result;
}

class MarkdownParseResult {
  const MarkdownParseResult({required this.ops, required this.imageSrcs});

  final List<Map<String, Object?>> ops;
  final List<String> imageSrcs;

  String get contentDelta => jsonEncode(ops);

  String get plainText {
    final buffer = StringBuffer();
    for (final op in ops) {
      final insert = op['insert'];
      if (insert is String) {
        buffer.write(insert);
      } else {
        buffer.write('￼');
      }
    }
    return buffer.toString();
  }
}

/// Parses the Markdown subset this app exports. Each source line becomes one
/// document line; unknown syntax stays plain text.
MarkdownParseResult markdownToDelta(String markdown) {
  final ops = <Map<String, Object?>>[];
  final imageSrcs = <String>[];
  final lines = markdown.replaceAll('\r\n', '\n').split('\n');

  for (final line in lines) {
    final trimmedRight = line.trimRight();
    if (trimmedRight == '---' || trimmedRight == '***') {
      ops.add(<String, Object?>{
        'insert': <String, Object?>{dividerEmbedType: ''},
      });
      ops.add(<String, Object?>{'insert': '\n'});
      continue;
    }
    final image = RegExp(r'^!\[[^\]]*\]\(([^)]+)\)$').firstMatch(trimmedRight);
    if (image != null) {
      final src = image.group(1)!;
      imageSrcs.add(src);
      ops.add(<String, Object?>{
        'insert': <String, Object?>{imageEmbedType: src},
      });
      ops.add(<String, Object?>{'insert': '\n'});
      continue;
    }

    var body = trimmedRight;
    final blockAttributes = <String, Object?>{};
    final header = RegExp(r'^(#{1,6})\s+(.*)$').firstMatch(body);
    final todo = RegExp(r'^[-*]\s+\[( |x|X)\]\s+(.*)$').firstMatch(body);
    final bullet = RegExp(r'^[-*]\s+(.*)$').firstMatch(body);
    final ordered = RegExp(r'^\d+\.\s+(.*)$').firstMatch(body);
    final quote = RegExp(r'^>\s?(.*)$').firstMatch(body);
    if (header != null) {
      blockAttributes['header'] = header.group(1)!.length.clamp(1, 3);
      body = header.group(2)!;
    } else if (todo != null) {
      blockAttributes['list'] =
          todo.group(1) == ' ' ? 'unchecked' : 'checked';
      body = todo.group(2)!;
    } else if (ordered != null) {
      blockAttributes['list'] = 'ordered';
      body = ordered.group(1)!;
    } else if (bullet != null) {
      blockAttributes['list'] = 'bullet';
      body = bullet.group(1)!;
    } else if (quote != null) {
      blockAttributes['blockquote'] = true;
      body = quote.group(1)!;
    }
    ops.addAll(_parseInline(body));
    ops.add(<String, Object?>{
      'insert': '\n',
      if (blockAttributes.isNotEmpty) 'attributes': blockAttributes,
    });
  }
  if (ops.isEmpty) {
    ops.add(<String, Object?>{'insert': '\n'});
  }
  return MarkdownParseResult(ops: ops, imageSrcs: imageSrcs);
}

final List<({RegExp pattern, String kind})> _inlinePatterns = [
  (pattern: RegExp(r'\[([^\]]*)\]\(([^)]+)\)'), kind: 'link'),
  (pattern: RegExp(r'\*\*(.+?)\*\*'), kind: 'bold'),
  (pattern: RegExp(r'~~(.+?)~~'), kind: 'strike'),
  (pattern: RegExp(r'<u>(.+?)</u>'), kind: 'underline'),
  (pattern: RegExp(r'`([^`]+)`'), kind: 'code'),
  (pattern: RegExp(r'\*([^*]+)\*'), kind: 'italic'),
];

List<Map<String, Object?>> _parseInline(String text) {
  if (text.isEmpty) {
    return [];
  }
  ({RegExp pattern, String kind})? best;
  Match? bestMatch;
  for (final candidate in _inlinePatterns) {
    final match = candidate.pattern.firstMatch(text);
    if (match != null &&
        (bestMatch == null || match.start < bestMatch.start)) {
      best = candidate;
      bestMatch = match;
    }
  }
  if (best == null || bestMatch == null) {
    return [<String, Object?>{'insert': text}];
  }
  final ops = <Map<String, Object?>>[];
  if (bestMatch.start > 0) {
    ops.addAll(_parseInline(text.substring(0, bestMatch.start)));
  }
  final inner = bestMatch.group(1)!;
  if (best.kind == 'link') {
    final url = bestMatch.group(2)!;
    for (final op in _parseInline(inner)) {
      final attributes =
          (op['attributes'] as Map<String, Object?>?) ?? <String, Object?>{};
      ops.add(<String, Object?>{
        'insert': op['insert'],
        'attributes': {...attributes, 'link': url},
      });
    }
  } else {
    for (final op in _parseInline(inner)) {
      final attributes =
          (op['attributes'] as Map<String, Object?>?) ?? <String, Object?>{};
      ops.add(<String, Object?>{
        'insert': op['insert'],
        'attributes': {...attributes, best.kind: true},
      });
    }
  }
  if (bestMatch.end < text.length) {
    ops.addAll(_parseInline(text.substring(bestMatch.end)));
  }
  return ops;
}