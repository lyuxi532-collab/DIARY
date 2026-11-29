import 'package:flutter/foundation.dart';

@immutable
class EntryProperty {
  const EntryProperty({required this.key, required this.value});

  final String key;
  final String value;
}

@immutable
class EntryTemplate {
  const EntryTemplate({
    required this.id,
    required this.name,
    required this.contentDelta,
  });

  final String id;
  final String name;
  final String contentDelta;
}
