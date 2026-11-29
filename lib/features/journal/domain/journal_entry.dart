import 'package:flutter/foundation.dart';

import '../../../core/utils/character_count.dart';
import '../../../core/utils/local_date.dart';

/// A journal entry as the UI knows it: no Drift types leak past the repository.
@immutable
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.localDate,
    required this.createdAt,
    required this.updatedAt,
    required this.contentDelta,
    required this.plainText,
    required this.revision,
    this.title,
    this.deletedAt,
    this.isPinned = false,
    this.isFavorite = false,
  });

  final String id;
  final String? title;
  final LocalDate localDate;

  /// UTC instant of creation/modification.
  final DateTime createdAt;
  final DateTime updatedAt;
  final String contentDelta;
  final String plainText;
  final int revision;
  final DateTime? deletedAt;

  /// Pinned entries float to the top of their day.
  final bool isPinned;

  /// Favorited entries collect under the drawer's 收藏 group.
  final bool isFavorite;

  bool get isDeleted => deletedAt != null;

  bool get hasTitle => (title ?? '').trim().isNotEmpty;

  /// Character count used by list metadata. CJK text has no spaces, so count
  /// non-whitespace runes rather than words.
  int get characterCount => characterCountOf(plainText);

  bool get isEmpty => (title ?? '').trim().isEmpty && plainText.trim().isEmpty;

  /// A one-line preview built from the body, never written into the document.
  String get preview {
    final collapsed = plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
    return collapsed;
  }

  JournalEntry copyWith({
    String? title,
    LocalDate? localDate,
    DateTime? updatedAt,
    String? contentDelta,
    String? plainText,
    int? revision,
    DateTime? deletedAt,
  }) {
    return JournalEntry(
      id: id,
      title: title ?? this.title,
      localDate: localDate ?? this.localDate,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      contentDelta: contentDelta ?? this.contentDelta,
      plainText: plainText ?? this.plainText,
      revision: revision ?? this.revision,
      deletedAt: deletedAt ?? this.deletedAt,
      isPinned: isPinned,
      isFavorite: isFavorite,
    );
  }
}

/// Attachment metadata as the UI knows it.
@immutable
class AttachmentRef {
  const AttachmentRef({
    required this.id,
    required this.entryId,
    required this.relativePath,
    required this.mimeType,
    required this.fileSize,
  });

  final String id;
  final String entryId;
  final String relativePath;
  final String mimeType;
  final int fileSize;
}

/// A crash-recovery draft (FR-027).
@immutable
class JournalDraft {
  const JournalDraft({
    required this.entryId,
    required this.contentDelta,
    required this.baseRevision,
    required this.savedAt,
    this.title,
  });

  final String entryId;
  final String? title;
  final String contentDelta;
  final int baseRevision;
  final DateTime savedAt;
}
