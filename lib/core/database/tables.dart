import 'package:drift/drift.dart';

/// `journal_entries` (PRD §9.1). Timestamps are stored as UTC epoch millis —
/// one shape only, never mixed with ISO strings.
@DataClassName('JournalEntryRow')
class JournalEntries extends Table {
  TextColumn get id => text()();

  /// NULL when the user never wrote a title (never an empty string).
  TextColumn get title => text().nullable()();

  /// Search-normalized title, maintained by the repository.
  TextColumn get titleNorm => text().withDefault(const Constant(''))();

  /// `YYYY-MM-DD`, the user-defined owning day.
  TextColumn get localDate => text()();

  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  TextColumn get timezoneId => text().nullable()();

  /// Quill Delta as JSON text.
  TextColumn get contentDelta => text()();
  TextColumn get plainText => text().withDefault(const Constant(''))();
  TextColumn get plainTextNorm => text().withDefault(const Constant(''))();

  IntColumn get revision => integer().withDefault(const Constant(1))();
  TextColumn get deviceId => text().withDefault(const Constant(''))();
  IntColumn get baseRevision => integer().nullable()();
  IntColumn get sortOrder => integer().nullable()();
  IntColumn get favoriteAt => integer().nullable()();
  IntColumn get deletedAt => integer().nullable()();
  IntColumn get schemaVersion => integer().withDefault(const Constant(1))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Attachment metadata; the bytes live under `application_support/journal/
/// attachments/<uuid>.<ext>` and the row only stores a relative path.
@DataClassName('AttachmentRow')
class Attachments extends Table {
  TextColumn get id => text()();
  TextColumn get entryId => text()();
  TextColumn get relativePath => text()();
  TextColumn get mimeType => text()();
  IntColumn get fileSize => integer()();
  TextColumn get sha256 => text()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Crash-recovery shadow row (FR-027). Never searched, never backed up.
@DataClassName('DraftRow')
class Drafts extends Table {
  TextColumn get entryId => text()();
  TextColumn get contentDelta => text()();
  TextColumn get title => text().nullable()();
  IntColumn get baseRevision => integer()();
  IntColumn get savedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {entryId};
}

/// A self-note on an entry ("comment to myself"). Private by design: no author
/// fields, no likes — just time + text, oldest first.
@DataClassName('EntryCommentRow')
class EntryComments extends Table {
  TextColumn get id => text()();
  TextColumn get entryId =>
      text().references(JournalEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get content => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// User-defined labels (FR-019). Names are unique, case kept as typed.
@DataClassName('TagRow')
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().unique()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Entry ↔ tag membership; removing either side removes the link.
@DataClassName('EntryTagRow')
class EntryTags extends Table {
  TextColumn get entryId =>
      text().references(JournalEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => {entryId, tagId};
}

/// Directed links between entries, shown in the reader's relation sheet.
@DataClassName('EntryRelationRow')
class EntryRelations extends Table {
  @ReferenceName('source_entry')
  TextColumn get sourceId =>
      text().references(JournalEntries, #id, onDelete: KeyAction.cascade)();
  @ReferenceName('target_entry')
  TextColumn get targetId =>
      text().references(JournalEntries, #id, onDelete: KeyAction.cascade)();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {sourceId, targetId};
}

/// Free-form key/value metadata attached to one entry.
@DataClassName('EntryPropertyRow')
class EntryProperties extends Table {
  TextColumn get entryId =>
      text().references(JournalEntries, #id, onDelete: KeyAction.cascade)();
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {entryId, key};
}

/// Reusable entry body saved from the overflow menu.
@DataClassName('EntryTemplateRow')
class EntryTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get contentDelta => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Non-critical preferences (FR-024).
@DataClassName('AppPreferenceRow')
class AppPreferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
