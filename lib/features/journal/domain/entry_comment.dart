import 'package:flutter/foundation.dart';

/// A self-note left on an entry. Private by construction: there is no author,
/// no likes, no replies — just a timestamp and text, shown oldest first.
@immutable
class EntryComment {
  const EntryComment({
    required this.id,
    required this.entryId,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String entryId;
  final String content;
  final DateTime createdAt;
}
