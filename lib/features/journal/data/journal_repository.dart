import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/storage/attachment_store.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/local_date.dart';
import '../../../core/utils/text_norm.dart';
import '../domain/day_count.dart';
import '../domain/entry_comment.dart';
import '../domain/entry_extra.dart';
import '../domain/journal_entry.dart';
import '../domain/journal_tag.dart';
import '../domain/restorable_entry.dart';
import '../domain/search_filter.dart';

/// The single write path for journals (house rule 5).
///
/// Every mutation: persist first (inside a transaction), then let the DAO
/// streams republish. Recoverable failures come back as typed [Failure]s.
class JournalRepository {
  JournalRepository({
    required AppDatabase db,
    required Clock clock,
    required AttachmentStore attachments,
    required Future<String> Function() deviceId,
    required Uuid uuid,
  }) : _db = db,
       _clock = clock,
       _attachments = attachments,
       _deviceId = deviceId,
       _uuid = uuid;

  final AppDatabase _db;
  final Clock _clock;
  final AttachmentStore _attachments;
  final Future<String> Function() _deviceId;
  final Uuid _uuid;

  /// Per-entry serialization so a slow write can never clobber a newer one
  /// (PRD §8.7).
  final Map<String, Future<void>> _pendingWrites = <String, Future<void>>{};

  static const String emptyDelta = '[{"insert":"\\n"}]';

  // ------------------------------------------------------------------ reads

  Stream<void> watchChanges() async* {
    await for (final _ in _db.tableUpdates()) {
      yield null;
    }
  }

  Stream<List<JournalEntry>> watchOnDate(LocalDate date) {
    return _db
        .watchEntriesOnDate(date.toIso())
        .map((rows) => rows.map(_toEntry).toList(growable: false));
  }

  Stream<List<JournalEntry>> watchRecent() {
    return _db.watchRecent().map(
      (rows) => rows.map(_toEntry).toList(growable: false),
    );
  }

  Stream<List<JournalEntry>> watchMonth(int year, int month) {
    final prefix =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    return _db
        .watchMonth(prefix)
        .map((rows) => rows.map(_toEntry).toList(growable: false));
  }

  Stream<List<JournalEntry>> watchArchive() => watchRecent();

  // ----------------------------------------------------------------- comments

  Stream<List<EntryComment>> watchComments(String entryId) {
    return _db
        .watchComments(entryId)
        .map((rows) => rows.map(_toComment).toList(growable: false));
  }

  Stream<int> watchCommentCount(String entryId) {
    return _db.watchCommentCount(entryId);
  }

  Future<Result<EntryComment>> addComment({
    required String entryId,
    required String content,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      return const Err(InvalidInputFailure('comment is empty'));
    }
    try {
      final now = _clock.now().toUtc();
      final id = _newId();
      await _db.insertComment(
        EntryCommentsCompanion.insert(
          id: id,
          entryId: entryId,
          content: trimmed,
          createdAt: now.millisecondsSinceEpoch,
        ),
      );
      return Ok(
        EntryComment(
          id: id,
          entryId: entryId,
          content: trimmed,
          createdAt: now,
        ),
      );
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  /// Same month/day in previous years, newest year first.
  Stream<List<JournalEntry>> watchOnThisDay(LocalDate day) {
    final iso = day.toIso();
    final monthDay = iso.substring(5);
    return _db
        .watchOnThisDay(monthDay, iso)
        .map((rows) => rows.map(_toEntry).toList(growable: false));
  }

  /// Previous / next entries in reading order, for the reader footer.
  Future<({JournalEntry? older, JournalEntry? newer})> neighbours(
    String id,
  ) async {
    final row = await _db.entryById(id);
    if (row == null) {
      return (older: null, newer: null);
    }
    final older = await _db.olderThan(row.localDate, row.createdAt);
    final newer = await _db.newerThan(row.localDate, row.createdAt);
    return (
      older: older == null ? null : _toEntry(older),
      newer: newer == null ? null : _toEntry(newer),
    );
  }

  Stream<List<JournalEntry>> watchTrash() {
    return _db.watchTrash().map(
      (rows) => rows.map(_toEntry).toList(growable: false),
    );
  }

  Stream<JournalEntry?> watchEntry(String id) {
    return _db.watchEntry(id).map((row) => row == null ? null : _toEntry(row));
  }

  /// One entry per writing day, for the heatmap in the drawer.
  Stream<List<DayCount>> watchDayCountsSince(LocalDate since) {
    return _db.watchDayCountsSince(since.toIso());
  }

  /// 「第 N 天」ordinal for a day (design.md §4.1).
  Stream<int> watchWritingDayOrdinal(LocalDate date) {
    return _db.watchWritingDayOrdinal(date.toIso());
  }

  Stream<List<DayCount>> watchMonthCounts(int year, int month) {
    final prefix =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    return _db.watchMonthCounts(prefix);
  }

  Future<JournalEntry?> findById(String id) async {
    final row = await _db.entryById(id);
    return row == null ? null : _toEntry(row);
  }

  Future<int> countEntries() => _db.countEntries();

  /// Search (PRD §9.5): every term must match; title hits sort first.
  ///
  /// [filter] narrows the result set by what the entry carries (images or
  /// self-comments); the id sets are read once per search, not per row.
  Future<Result<List<JournalEntry>>> search(
    String query, {
    SearchFilter filter = SearchFilter.all,
    String? tagId,
  }) async {
    final terms = searchTerms(query);
    if (terms.isEmpty && tagId == null) {
      return const Ok<List<JournalEntry>>(<JournalEntry>[]);
    }
    try {
      var entries = terms.isEmpty
          ? <JournalEntry>[]
          : (await _db.searchEntries(terms)).map(_toEntry).toList();
      if (tagId != null) {
        final tagged = await _db.entryIdsWithTag(tagId);
        if (terms.isEmpty) {
          final rows = await _db.watchEntriesByTag(tagId).first;
          entries = rows.map(_toEntry).toList();
        } else {
          entries = entries.where((e) => tagged.contains(e.id)).toList();
        }
      }
      if (filter != SearchFilter.all) {
        final ids = filter == SearchFilter.withImages
            ? await _db.entryIdsWithAttachments()
            : await _db.entryIdsWithComments();
        entries = entries.where((entry) => ids.contains(entry.id)).toList();
      }
      entries.sort((a, b) {
        final aTitle = _titleMatches(a, terms) ? 0 : 1;
        final bTitle = _titleMatches(b, terms) ? 0 : 1;
        if (aTitle != bTitle) {
          return aTitle.compareTo(bTitle);
        }
        final byDate = b.localDate.compareTo(a.localDate);
        if (byDate != 0) {
          return byDate;
        }
        return b.createdAt.compareTo(a.createdAt);
      });
      return Ok<List<JournalEntry>>(entries);
    } catch (error, stack) {
      return Err<List<JournalEntry>>(
        PersistFailure(cause: error, stackTrace: stack),
      );
    }
  }

  bool _titleMatches(JournalEntry entry, List<String> terms) {
    final title = normalizeForSearch(entry.title ?? '');
    if (title.isEmpty) {
      return false;
    }
    return terms.every(title.contains);
  }

  // ----------------------------------------------------------------- writes

  Future<Result<JournalEntry>> create({LocalDate? date, String? title}) async {
    try {
      final now = _clock.now().toUtc();
      final id = _newId();
      final deviceId = await _deviceId();
      final companion = JournalEntriesCompanion.insert(
        id: id,
        localDate: (date ?? LocalDate.fromDateTime(_clock.now())).toIso(),
        createdAt: now.millisecondsSinceEpoch,
        updatedAt: now.millisecondsSinceEpoch,
        contentDelta: emptyDelta,
        title: Value(title),
        titleNorm: Value(normalizeForSearch(title ?? '')),
        deviceId: Value(deviceId),
        timezoneId: Value(_timezoneName()),
        revision: const Value(1),
        schemaVersion: const Value(1),
      );
      await _db.insertEntry(companion);
      final entry = await findById(id);
      if (entry == null) {
        return const Err(NotFoundFailure());
      }
      return Ok(entry);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  /// Autosave write: draft shadow row first, then the entry, then draft
  /// invalidation (FR-011 / FR-027).
  Future<Result<void>> save({
    required String id,
    required String? title,
    required String contentDelta,
    required String plainText,
  }) {
    return _serialize(id, () async {
      final row = await _db.entryById(id);
      if (row == null) {
        return const Err<void>(NotFoundFailure());
      }
      final revision = row.revision + 1;
      final now = _clock.now().toUtc().millisecondsSinceEpoch;
      final normalizedTitle = (title ?? '').trim();
      try {
        await _db.upsertDraft(
          DraftsCompanion.insert(
            entryId: id,
            contentDelta: contentDelta,
            title: Value(normalizedTitle.isEmpty ? null : normalizedTitle),
            baseRevision: revision,
            savedAt: now,
          ),
        );
        await _db.transaction(() async {
          await _db.updateEntry(
            JournalEntriesCompanion(
              id: Value(id),
              title: Value(normalizedTitle.isEmpty ? null : normalizedTitle),
              titleNorm: Value(normalizeForSearch(normalizedTitle)),
              contentDelta: Value(contentDelta),
              plainText: Value(plainText),
              plainTextNorm: Value(normalizeForSearch(plainText)),
              updatedAt: Value(now),
              revision: Value(revision),
              baseRevision: Value(row.revision),
            ),
          );
        });
        await _db.deleteDraft(id);
        return const Ok<void>(null);
      } catch (error, stack) {
        return Err<void>(PersistFailure(cause: error, stackTrace: stack));
      }
    });
  }

  /// Pins an entry to the top of its day. Uses the reserved `sort_order`
  /// column, so no schema change is needed.
  Future<Result<void>> setPinned(String id, bool pinned) async {
    try {
      final now = _clock.now().toUtc().millisecondsSinceEpoch;
      await _db.updateEntry(
        JournalEntriesCompanion(
          id: Value(id),
          sortOrder: Value(pinned ? now : null),
        ),
      );
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  // --------------------------------------------------------------- favorites

  Stream<List<JournalEntry>> watchFavorites() {
    return _db.watchFavorites().map(
      (rows) => rows.map(_toEntry).toList(growable: false),
    );
  }

  Future<Result<void>> setFavorite(String id, bool favorite) async {
    try {
      await _db.updateEntry(
        JournalEntriesCompanion(
          id: Value(id),
          favoriteAt: Value(
            favorite ? _clock.now().toUtc().millisecondsSinceEpoch : null,
          ),
        ),
      );
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  // -------------------------------------------------------------------- tags

  Stream<List<JournalTag>> watchTags() {
    return _db.watchTagsWithCounts().map(
      (rows) => rows
          .map(
            (row) => JournalTag(
              id: row.tag.id,
              name: row.tag.name,
              entryCount: row.count,
            ),
          )
          .toList(growable: false),
    );
  }

  Stream<List<JournalTag>> watchTagsForEntry(String entryId) {
    return _db.watchTagsForEntry(entryId).map(
      (rows) => rows
          .map((row) => JournalTag(id: row.id, name: row.name))
          .toList(growable: false),
    );
  }

  Stream<List<JournalEntry>> watchEntriesByTag(String tagId) {
    return _db.watchEntriesByTag(tagId).map(
      (rows) => rows.map(_toEntry).toList(growable: false),
    );
  }

  Future<Result<JournalTag>> createTag(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Err(InvalidInputFailure('tag name is empty'));
    }
    try {
      final existing = await _db.tagByName(trimmed);
      if (existing != null) {
        return Ok(JournalTag(id: existing.id, name: existing.name));
      }
      final id = _newId();
      await _db.insertTag(
        TagsCompanion.insert(
          id: id,
          name: trimmed,
          createdAt: _clock.now().toUtc().millisecondsSinceEpoch,
        ),
      );
      return Ok(JournalTag(id: id, name: trimmed));
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  Future<Result<void>> renameTag(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Err(InvalidInputFailure('tag name is empty'));
    }
    try {
      final existing = await _db.tagByName(trimmed);
      if (existing != null && existing.id != id) {
        return const Err(InvalidInputFailure('tag name already exists'));
      }
      await _db.renameTagRow(id, trimmed);
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  Future<Result<void>> deleteTag(String id) async {
    try {
      await _db.deleteTagRow(id);
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  Future<Result<void>> setEntryTags(String entryId, List<String> tagIds) async {
    try {
      await _db.transaction(() => _db.replaceEntryTags(entryId, tagIds));
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  Future<List<JournalTag>> tagsForEntry(String entryId) async {
    final rows = await _db.watchTagsForEntry(entryId).first;
    return rows
        .map((row) => JournalTag(id: row.id, name: row.name))
        .toList(growable: false);
  }

  Future<List<RestorableTag>> tagsForBackup() async {
    final rows = await _db.allTags();
    return rows
        .map(
          (row) => RestorableTag(
            id: row.id,
            name: row.name,
            createdAt: row.createdAt,
          ),
        )
        .toList(growable: false);
  }

  Future<List<RestorableEntryTag>> entryTagsForBackup() async {
    final rows = await _db.allEntryTags();
    return rows
        .map(
          (row) =>
              RestorableEntryTag(entryId: row.entryId, tagId: row.tagId),
        )
        .toList(growable: false);
  }

  Future<List<RestorableEntryRelation>> entryRelationsForBackup() async {
    final rows = await _db.allEntryRelations();
    return rows
        .map(
          (row) => RestorableEntryRelation(
            sourceId: row.sourceId,
            targetId: row.targetId,
            createdAt: row.createdAt,
          ),
        )
        .toList(growable: false);
  }

  Future<List<RestorableEntryProperty>> entryPropertiesForBackup() async {
    final rows = await _db.allEntryProperties();
    return rows
        .map(
          (row) => RestorableEntryProperty(
            entryId: row.entryId,
            key: row.key,
            value: row.value,
          ),
        )
        .toList(growable: false);
  }

  Future<List<RestorableEntryTemplate>> entryTemplatesForBackup() async {
    final rows = await _db.allEntryTemplates();
    return rows
        .map(
          (row) => RestorableEntryTemplate(
            id: row.id,
            name: row.name,
            contentDelta: row.contentDelta,
            createdAt: row.createdAt,
          ),
        )
        .toList(growable: false);
  }

  Stream<List<JournalEntry>> watchRelatedEntries(String entryId) {
    return _db.watchRelatedEntries(entryId).map(
      (rows) => rows.map(_toEntry).toList(growable: false),
    );
  }

  Stream<Set<String>> watchRelatedIds(String entryId) =>
      _db.watchRelatedIds(entryId);

  Future<Result<void>> setEntryRelation(
    String sourceId,
    String targetId,
    bool linked,
  ) async {
    if (sourceId == targetId) {
      return const Err(InvalidInputFailure('an entry cannot link to itself'));
    }
    try {
      await _db.setEntryRelation(sourceId, targetId, linked);
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  Stream<List<EntryProperty>> watchEntryProperties(String entryId) {
    return _db.watchEntryProperties(entryId).map(
      (rows) => rows
          .map((row) => EntryProperty(key: row.key, value: row.value))
          .toList(growable: false),
    );
  }

  Future<Result<void>> setEntryProperty(
    String entryId,
    String key,
    String value,
  ) async {
    final trimmedKey = key.trim();
    if (trimmedKey.isEmpty) {
      return const Err(InvalidInputFailure('property key is empty'));
    }
    try {
      await _db.setEntryProperty(entryId, trimmedKey, value.trim());
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  Future<Result<void>> deleteEntryProperty(String entryId, String key) async {
    try {
      await _db.deleteEntryProperty(entryId, key);
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  Stream<List<EntryTemplate>> watchEntryTemplates() {
    return _db.watchEntryTemplates().map(
      (rows) => rows
          .map(
            (row) => EntryTemplate(
              id: row.id,
              name: row.name,
              contentDelta: row.contentDelta,
            ),
          )
          .toList(growable: false),
    );
  }

  Future<Result<void>> saveTemplate({
    required String name,
    required String contentDelta,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return const Err(InvalidInputFailure('template name is empty'));
    }
    try {
      await _db.insertEntryTemplate(
        EntryTemplatesCompanion.insert(
          id: _newId(),
          name: trimmed,
          contentDelta: contentDelta,
          createdAt: _clock.now().toUtc().millisecondsSinceEpoch,
        ),
      );
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  /// Removes one image: the embed is gone from the document already, so the
  /// row and the file follow (FR-009).
  Future<Result<void>> removeAttachment(String id) async {
    try {
      final row = await _db.attachmentById(id);
      if (row == null) {
        return const Ok<void>(null);
      }
      await _db.deleteAttachmentRow(id);
      await _attachments.deleteRelativePath(row.relativePath);
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  /// Additive, all-or-nothing import (FR-028): every entry and attachment row
  /// lands in one transaction; existing ids are skipped, never overwritten.
  Future<Result<int>> importEntries({
    required List<RestorableEntry> entries,
    List<RestorableAttachment> attachments = const [],
  }) async {
    try {
      final deviceId = await _deviceId();
      var inserted = 0;
      await _db.transaction(() async {
        for (final entry in entries) {
          if (await _db.entryById(entry.id) != null) {
            continue;
          }
          await _db.insertEntry(
            JournalEntriesCompanion.insert(
              id: entry.id,
              localDate: entry.localDate.toIso(),
              createdAt: entry.createdAt.millisecondsSinceEpoch,
              updatedAt: entry.updatedAt.millisecondsSinceEpoch,
              contentDelta: entry.contentDelta,
              title: Value(entry.title),
              plainText: Value(entry.plainText),
              plainTextNorm: Value(normalizeForSearch(entry.plainText)),
              revision: const Value(1),
              deviceId: Value(deviceId),
              favoriteAt: Value(entry.favoriteAt),
              schemaVersion: const Value(1),
            ),
          );
          inserted++;
        }
        for (final attachment in attachments) {
          await _db.insertAttachment(
            AttachmentsCompanion.insert(
              id: attachment.id,
              entryId: attachment.entryId,
              relativePath: attachment.relativePath,
              mimeType: attachment.mimeType,
              fileSize: attachment.fileSize,
              sha256: attachment.sha256,
              createdAt: _clock.now().toUtc().millisecondsSinceEpoch,
            ),
          );
        }
      });
      return Ok(inserted);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  /// Rewrites welcome notes seeded before the rename.
  Future<void> rewriteStaleWelcomeNotes({
    required String oldPrefix,
    required String text,
  }) async {
    final rows = await _db.entriesWithPlainTextPrefix(oldPrefix);
    for (final row in rows) {
      final paragraphs = text
          .split('\n\n')
          .where((line) => line.trim().isNotEmpty)
          .toList();
      final ops = <Map<String, Object?>>[
        for (final paragraph in paragraphs)
          <String, Object?>{'insert': '${paragraph.trim()}\n'},
      ];
      await save(
        id: row.id,
        title: row.title,
        contentDelta: jsonEncode(ops),
        plainText: paragraphs.map((line) => line.trim()).join('\n'),
      );
    }
  }

  /// Seeds the one-time welcome note that explains what this app is.
  Future<void> seedWelcomeNote(String text) async {
    final now = LocalDate.fromDateTime(_clock.now());
    final created = await create(date: now);
    if (created is! Ok<JournalEntry>) {
      return;
    }
    final entry = created.value;
    final paragraphs = text
        .split('\n\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();
    final ops = <Map<String, Object?>>[
      for (final paragraph in paragraphs)
        <String, Object?>{'insert': '${paragraph.trim()}\n'},
    ];
    await save(
      id: entry.id,
      title: null,
      contentDelta: jsonEncode(ops),
      plainText: paragraphs.map((line) => line.trim()).join('\n'),
    );
  }

  Future<Result<void>> updateLocalDate(String id, LocalDate date) async {
    try {
      final now = _clock.now().toUtc().millisecondsSinceEpoch;
      await _db.updateEntry(
        JournalEntriesCompanion(
          id: Value(id),
          localDate: Value(date.toIso()),
          updatedAt: Value(now),
        ),
      );
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  Future<Result<void>> softDelete(String id) async {
    try {
      await _db.markDeleted(id, _clock.now().toUtc().millisecondsSinceEpoch);
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  Future<Result<void>> restore(String id) async {
    try {
      await _db.restoreEntry(id);
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  /// Permanent deletion: attachment files go first only after the row is gone,
  /// so a failure can never leave a referenced-but-missing attachment.
  Future<Result<void>> purge(String id) async {
    try {
      final attachments = await _db.attachmentsForEntry(id);
      await _db.transaction(() async {
        for (final attachment in attachments) {
          await _db.deleteAttachmentRow(attachment.id);
        }
        await _db.deleteDraft(id);
        await _db.deleteEntryRow(id);
      });
      for (final attachment in attachments) {
        await _attachments.deleteRelativePath(attachment.relativePath);
      }
      return const Ok<void>(null);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  /// A "+" press must not leave an empty entry behind: if nothing was written
  /// and no image was attached, the row is removed instead of being saved.
  Future<Result<bool>> purgeIfEmpty(String id) async {
    try {
      final row = await _db.entryById(id);
      if (row == null) {
        return const Ok<bool>(true);
      }
      final hasTitle = (row.title ?? '').trim().isNotEmpty;
      final hasText = row.plainText.trim().isNotEmpty;
      final attachments = await _db.attachmentsForEntry(id);
      if (hasTitle || hasText || attachments.isNotEmpty) {
        return const Ok<bool>(false);
      }
      await _db.transaction(() async {
        await _db.deleteDraft(id);
        await _db.deleteEntryRow(id);
      });
      return const Ok<bool>(true);
    } catch (error, stack) {
      return Err<bool>(PersistFailure(cause: error, stackTrace: stack));
    }
  }

  /// Startup sweep for empty rows left behind by a kill inside a fresh editor.
  Future<int> purgeEmptyEntries() async {
    try {
      final rows = await _db.emptyEntries();
      var removed = 0;
      for (final row in rows) {
        final attachments = await _db.attachmentsForEntry(row.id);
        if (attachments.isNotEmpty) {
          continue;
        }
        final result = await purgeIfEmpty(row.id);
        if (result.isOk) {
          removed++;
        }
      }
      return removed;
    } catch (_) {
      return 0;
    }
  }

  /// Trash retention (FR-030): 30 days, then purge rows and unreferenced files.
  Future<int> purgeExpired({
    Duration retention = const Duration(days: 30),
  }) async {
    final cutoff = _clock
        .now()
        .toUtc()
        .subtract(retention)
        .millisecondsSinceEpoch;
    final expired = await _db.expiredDeletedEntries(cutoff);
    var purged = 0;
    for (final row in expired) {
      final result = await purge(row.id);
      if (result.isOk) {
        purged++;
      }
    }
    return purged;
  }

  // ------------------------------------------------------------ attachments

  Future<Result<AttachmentRef>> attachImage({
    required String entryId,
    required Uint8List bytes,
    required String extension,
  }) async {
    final stored = await _attachments.store(
      entryId: entryId,
      bytes: bytes,
      extension: extension,
      mimeType: _mimeForExtension(extension),
    );
    return switch (stored) {
      Ok(:final value) => await _insertAttachment(value),
      Err(:final failure) => Err(failure),
    };
  }

  Future<Result<AttachmentRef>> _insertAttachment(
    StoredAttachment stored,
  ) async {
    try {
      await _db.insertAttachment(
        AttachmentsCompanion.insert(
          id: stored.id,
          entryId: stored.entryId,
          relativePath: stored.relativePath,
          mimeType: stored.mimeType,
          fileSize: stored.fileSize,
          sha256: stored.sha256,
          width: Value(stored.width),
          height: Value(stored.height),
          createdAt: _clock.now().toUtc().millisecondsSinceEpoch,
        ),
      );
      return Ok(
        AttachmentRef(
          id: stored.id,
          entryId: stored.entryId,
          relativePath: stored.relativePath,
          mimeType: stored.mimeType,
          fileSize: stored.fileSize,
        ),
      );
    } catch (error, stack) {
      await _attachments.deleteRelativePath(stored.relativePath);
      return Err<AttachmentRef>(
        AttachmentFailure(cause: error, stackTrace: stack),
      );
    }
  }

  Future<AttachmentRef?> findAttachment(String id) async {
    final row = await _db.attachmentById(id);
    if (row == null) {
      return null;
    }
    return AttachmentRef(
      id: row.id,
      entryId: row.entryId,
      relativePath: row.relativePath,
      mimeType: row.mimeType,
      fileSize: row.fileSize,
    );
  }

  Future<File> attachmentFile(String relativePath) =>
      _attachments.resolve(relativePath);

  Future<List<AttachmentRef>> attachmentsFor(String entryId) async {
    final rows = await _db.attachmentsForEntry(entryId);
    return rows
        .map(
          (row) => AttachmentRef(
            id: row.id,
            entryId: row.entryId,
            relativePath: row.relativePath,
            mimeType: row.mimeType,
            fileSize: row.fileSize,
          ),
        )
        .toList(growable: false);
  }

  Future<int> storageBytes() => _attachments.totalOccupiedBytes();

  // ---------------------------------------------------------------- drafts

  Future<JournalDraft?> draftFor(String entryId) async {
    final row = await _db.draftFor(entryId);
    if (row == null) {
      return null;
    }
    return JournalDraft(
      entryId: row.entryId,
      title: row.title,
      contentDelta: row.contentDelta,
      baseRevision: row.baseRevision,
      savedAt: DateTime.fromMillisecondsSinceEpoch(row.savedAt, isUtc: true),
    );
  }

  Future<void> discardDraft(String entryId) => _db.deleteDraft(entryId);

  /// All-or-nothing restore (FR-022): one transaction, wiped first, so a
  /// failure leaves the previous data intact.
  Future<Result<int>> restoreAll({
    required List<RestorableEntry> entries,
    required List<RestorableAttachment> attachments,
    List<RestorableTag> tags = const [],
    List<RestorableEntryTag> entryTags = const [],
    List<RestorableEntryRelation> relations = const [],
    List<RestorableEntryProperty> properties = const [],
    List<RestorableEntryTemplate> templates = const [],
  }) async {
    try {
      final deviceId = await _deviceId();
      await _db.transaction(() async {
        await _db.deleteAllEntries();
        await _db.deleteAllTags();
        await _db.deleteAllEntryTemplates();
        for (final entry in entries) {
          await _db.insertEntry(
            JournalEntriesCompanion.insert(
              id: entry.id,
              localDate: entry.localDate.toIso(),
              createdAt: entry.createdAt.millisecondsSinceEpoch,
              updatedAt: entry.updatedAt.millisecondsSinceEpoch,
              contentDelta: entry.contentDelta,
              title: Value(entry.title),
              plainText: Value(entry.plainText),
              plainTextNorm: Value(normalizeForSearch(entry.plainText)),
              revision: const Value(1),
              deviceId: Value(deviceId),
              favoriteAt: Value(entry.favoriteAt),
              schemaVersion: const Value(1),
            ),
          );
        }
        for (final tag in tags) {
          await _db.insertTag(
            TagsCompanion.insert(
              id: tag.id,
              name: tag.name,
              createdAt: tag.createdAt,
            ),
          );
        }
        final tagsByEntry = <String, List<String>>{};
        for (final link in entryTags) {
          tagsByEntry.putIfAbsent(link.entryId, () => []).add(link.tagId);
        }
        for (final entry in tagsByEntry.entries) {
          await _db.replaceEntryTags(entry.key, entry.value);
        }
        for (final relation in relations) {
          await _db.insertEntryRelation(
            EntryRelationsCompanion.insert(
              sourceId: relation.sourceId,
              targetId: relation.targetId,
              createdAt: relation.createdAt,
            ),
          );
        }
        for (final property in properties) {
          await _db.insertEntryProperty(
            EntryPropertiesCompanion.insert(
              entryId: property.entryId,
              key: property.key,
              value: property.value,
            ),
          );
        }
        for (final template in templates) {
          await _db.restoreEntryTemplate(
            EntryTemplatesCompanion.insert(
              id: template.id,
              name: template.name,
              contentDelta: template.contentDelta,
              createdAt: template.createdAt,
            ),
          );
        }
        for (final attachment in attachments) {
          await _db.insertAttachment(
            AttachmentsCompanion.insert(
              id: attachment.id,
              entryId: attachment.entryId,
              relativePath: attachment.relativePath,
              mimeType: attachment.mimeType,
              fileSize: attachment.fileSize,
              sha256: attachment.sha256,
              createdAt: _clock.now().toUtc().millisecondsSinceEpoch,
            ),
          );
        }
      });
      return Ok(entries.length);
    } catch (error, stack) {
      return Err(PersistFailure(cause: error, stackTrace: stack));
    }
  }
  // --------------------------------------------------------------- export

  Future<List<JournalEntry>> entriesForExport() async {
    final rows = await _db.entriesForExport();
    return rows.map(_toEntry).toList(growable: false);
  }

  Future<List<AttachmentRef>> allAttachments() async {
    final rows = await _db.allAttachments();
    return rows
        .map(
          (row) => AttachmentRef(
            id: row.id,
            entryId: row.entryId,
            relativePath: row.relativePath,
            mimeType: row.mimeType,
            fileSize: row.fileSize,
          ),
        )
        .toList(growable: false);
  }

  // --------------------------------------------------------------- helpers

  Future<T> _serialize<T>(String id, Future<T> Function() action) async {
    final previous = _pendingWrites[id] ?? Future<void>.value();
    final completer = Completer<void>();
    _pendingWrites[id] = completer.future;
    try {
      await previous;
      return await action();
    } finally {
      completer.complete();
      if (identical(_pendingWrites[id], completer.future)) {
        _pendingWrites.remove(id);
      }
    }
  }

  JournalEntry _toEntry(JournalEntryRow row) {
    return JournalEntry(
      id: row.id,
      title: row.title,
      localDate: LocalDate.parseOrEpoch(row.localDate),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row.updatedAt,
        isUtc: true,
      ),
      contentDelta: row.contentDelta,
      plainText: row.plainText,
      revision: row.revision,
      isPinned: row.sortOrder != null,
      isFavorite: row.favoriteAt != null,
      deletedAt: row.deletedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.deletedAt!, isUtc: true),
    );
  }

  String _newId() => _uuid.v4();

  EntryComment _toComment(EntryCommentRow row) {
    return EntryComment(
      id: row.id,
      entryId: row.entryId,
      content: row.content,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row.createdAt,
        isUtc: true,
      ),
    );
  }

  String _timezoneName() {
    try {
      return _clock.now().timeZoneName;
    } catch (_) {
      return 'UTC';
    }
  }

  String _mimeForExtension(String extension) {
    switch (extension.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return 'image/jpeg';
    }
  }
}
