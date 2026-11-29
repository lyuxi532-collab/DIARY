import '../../../core/utils/local_date.dart';

/// Transfer object used by restore; deliberately independent of the UI model so
/// the backup format can evolve on its own schedule.
class RestorableEntry {
  const RestorableEntry({
    required this.id,
    required this.localDate,
    required this.createdAt,
    required this.updatedAt,
    required this.contentDelta,
    required this.plainText,
    this.title,
    this.favoriteAt,
  });

  final String id;
  final String? title;
  final LocalDate localDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String contentDelta;
  final String plainText;
  final int? favoriteAt;
}

class RestorableTag {
  const RestorableTag({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  final String id;
  final String name;
  final int createdAt;
}

class RestorableEntryTag {
  const RestorableEntryTag({required this.entryId, required this.tagId});

  final String entryId;
  final String tagId;
}

class RestorableEntryRelation {
  const RestorableEntryRelation({
    required this.sourceId,
    required this.targetId,
    required this.createdAt,
  });

  final String sourceId;
  final String targetId;
  final int createdAt;
}

class RestorableEntryProperty {
  const RestorableEntryProperty({
    required this.entryId,
    required this.key,
    required this.value,
  });

  final String entryId;
  final String key;
  final String value;
}

class RestorableEntryTemplate {
  const RestorableEntryTemplate({
    required this.id,
    required this.name,
    required this.contentDelta,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String contentDelta;
  final int createdAt;
}

class RestorableAttachment {
  const RestorableAttachment({
    required this.id,
    required this.entryId,
    required this.relativePath,
    required this.mimeType,
    required this.fileSize,
    required this.sha256,
  });

  final String id;
  final String entryId;
  final String relativePath;
  final String mimeType;
  final int fileSize;
  final String sha256;
}
