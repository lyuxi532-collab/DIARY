import 'package:flutter/foundation.dart';

/// A user-defined label (FR-019) as the UI knows it.
@immutable
class JournalTag {
  const JournalTag({
    required this.id,
    required this.name,
    this.entryCount = 0,
  });

  final String id;
  final String name;
  final int entryCount;
}