import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/journal/domain/day_count.dart';
import '../../core/utils/local_date.dart';
import '../../core/utils/text_norm.dart';
import 'tables.dart';

part 'app_database.g.dart';

/// The local source of truth (PRD §8.6). Every write goes through a repository
/// that owns the transaction; DAO methods here stay mechanical.
@DriftDatabase(
  tables: [
    JournalEntries,
    Attachments,
    Drafts,
    AppPreferences,
    EntryComments,
    Tags,
    EntryTags,
    EntryRelations,
    EntryProperties,
    EntryTemplates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the app-private database file.
  static AppDatabase open() => AppDatabase(driftDatabase(name: 'journal'));

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      // Index set from PRD §9.1, created with schema v1 — not "later".
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_entries_date '
        'ON journal_entries(local_date DESC, created_at DESC)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_entries_deleted '
        'ON journal_entries(deleted_at)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_attachments_entry '
        'ON attachments(entry_id)',
      );
      await customStatement(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_attachments_path '
        'ON attachments(relative_path)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_comments_entry '
        'ON entry_comments(entry_id, created_at)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_entry_tags_tag '
        'ON entry_tags(tag_id)',
      );
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(entryComments);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_comments_entry '
          'ON entry_comments(entry_id, created_at)',
        );
      }
      if (from < 3) {
        await m.addColumn(journalEntries, journalEntries.favoriteAt);
        await m.createTable(tags);
        await m.createTable(entryTags);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_entry_tags_tag '
          'ON entry_tags(tag_id)',
        );
      }
      if (from < 4) {
        await m.createTable(entryRelations);
        await m.createTable(entryProperties);
        await m.createTable(entryTemplates);
      }
      if (from < 5) {
        await m.addColumn(journalEntries, journalEntries.titleNorm);
        final rows = await m.database.customSelect(
          'SELECT id, title FROM journal_entries WHERE title IS NOT NULL',
        ).get();
        for (final row in rows) {
          final title = row.read<String?>('title');
          if (title == null || title.isEmpty) {
            continue;
          }
          await m.database.customUpdate(
            'UPDATE journal_entries SET title_norm = ? WHERE id = ?',
            variables: [
              Variable<String>(normalizeForSearch(title)),
              Variable<String>(row.read<String>('id')),
            ],
            updates: {journalEntries},
          );
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA journal_mode = WAL');
      if (details.wasCreated) {
        return;
      }
      // Forward-only migrations land here as schemaVersion grows.
    },
  );

  // ---------------------------------------------------------------- entries

  Future<List<JournalEntryRow>> entriesWithPlainTextPrefix(String prefix) {
    return (select(
      journalEntries,
    )..where((t) => t.plainText.like('$prefix%') & t.deletedAt.isNull())).get();
  }

  Stream<List<JournalEntryRow>> watchEntriesOnDate(String isoDate) {
    return (select(journalEntries)
          ..where((t) => t.localDate.equals(isoDate) & t.deletedAt.isNull())
          ..orderBy([
            // Pinned entries first; NULL sort_order lands last in DESC.
            (t) =>
                OrderingTerm(expression: t.sortOrder, mode: OrderingMode.desc),
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Stream<List<JournalEntryRow>> watchRecent({int limit = 200}) {
    return (select(journalEntries)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.localDate, mode: OrderingMode.desc),
            (t) =>
                OrderingTerm(expression: t.sortOrder, mode: OrderingMode.desc),
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ])
          ..limit(limit))
        .watch();
  }

  Stream<List<JournalEntryRow>> watchMonth(String monthPrefix) {
    return (select(journalEntries)
          ..where(
            (t) => t.localDate.like('$monthPrefix%') & t.deletedAt.isNull(),
          )
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.localDate, mode: OrderingMode.desc),
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  /// Entries written on the same month/day in earlier years ("On This Day").
  /// The current day is excluded; the value is a reading surface, not a stat.
  Stream<List<JournalEntryRow>> watchOnThisDay(
    String monthDay,
    String todayIso,
  ) {
    return (select(journalEntries)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                t.localDate.like('%-$monthDay') &
                t.localDate.equals(todayIso).not(),
          )
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.localDate, mode: OrderingMode.desc),
          ])
          ..limit(12))
        .watch();
  }

  /// The entry written just before this one in (local_date, created_at) order.
  Future<JournalEntryRow?> olderThan(String localDate, int createdAt) {
    return (select(journalEntries)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                (t.localDate.isSmallerThanValue(localDate) |
                    (t.localDate.equals(localDate) &
                        t.createdAt.isSmallerThanValue(createdAt))),
          )
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.localDate, mode: OrderingMode.desc),
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// The entry written just after this one.
  Future<JournalEntryRow?> newerThan(String localDate, int createdAt) {
    return (select(journalEntries)
          ..where(
            (t) =>
                t.deletedAt.isNull() &
                (t.localDate.isBiggerThanValue(localDate) |
                    (t.localDate.equals(localDate) &
                        t.createdAt.isBiggerThanValue(createdAt))),
          )
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.localDate, mode: OrderingMode.asc),
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.asc),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  Stream<List<JournalEntryRow>> watchTrash() {
    return (select(journalEntries)
          ..where((t) => t.deletedAt.isNotNull())
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.deletedAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Stream<JournalEntryRow?> watchEntry(String id) {
    return (select(
      journalEntries,
    )..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<JournalEntryRow?> entryById(String id) {
    return (select(
      journalEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<JournalEntryRow>> entriesForExport() {
    return (select(journalEntries)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.localDate, mode: OrderingMode.asc),
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.asc),
          ]))
        .get();
  }

  Future<List<JournalEntryRow>> allEntriesIncludingDeleted() =>
      select(journalEntries).get();

  /// Search over `plain_text_norm` and title (PRD §9.5). Every term must match
  /// (AND); title hits are ordered first by the repository.
  Future<List<JournalEntryRow>> searchEntries(
    List<String> terms, {
    int limit = 300,
  }) {
    final query = select(journalEntries)..where((t) => t.deletedAt.isNull());
    for (final term in terms) {
      final escaped = term
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      final pattern = '%$escaped%';
      query.where(
        (t) =>
            t.plainTextNorm.like(pattern, escapeChar: r'\') |
            t.titleNorm.like(pattern, escapeChar: r'\'),
      );
    }
    query
      ..orderBy([
        (t) => OrderingTerm(expression: t.localDate, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
      ])
      ..limit(limit);
    return query.get();
  }

  /// Entry count per day since [sinceIso], for the writing heatmap.
  Stream<List<DayCount>> watchDayCountsSince(String sinceIso) {
    final countExp = journalEntries.id.count();
    final query = selectOnly(journalEntries)
      ..addColumns([journalEntries.localDate, countExp])
      ..where(
        journalEntries.deletedAt.isNull() &
            journalEntries.localDate.isBiggerOrEqualValue(sinceIso),
      )
      ..groupBy([journalEntries.localDate]);
    return query.watch().map((rows) {
      return rows
          .map(
            (row) => DayCount(
              date: LocalDate.parse(row.read(journalEntries.localDate)!),
              count: row.read(countExp) ?? 0,
            ),
          )
          .toList();
    });
  }

  /// 「第 N 天」: ordinal of [isoDate] among all distinct writing days
  /// (COUNT DISTINCT 归属日期 ≤ d, design.md §4.1). A fact, not a badge.
  Stream<int> watchWritingDayOrdinal(String isoDate) {
    final distinctDays = journalEntries.localDate.count(distinct: true);
    final query = selectOnly(journalEntries)
      ..addColumns([distinctDays])
      ..where(
        journalEntries.deletedAt.isNull() &
            journalEntries.localDate.isSmallerOrEqualValue(isoDate),
      );
    return query.watchSingle().map((row) => row.read(distinctDays) ?? 0);
  }

  Stream<List<DayCount>> watchMonthCounts(String monthPrefix) {
    final query = selectOnly(journalEntries)
      ..addColumns([journalEntries.localDate, journalEntries.id.count()])
      ..where(
        journalEntries.localDate.like('$monthPrefix%') &
            journalEntries.deletedAt.isNull(),
      )
      ..groupBy([journalEntries.localDate]);
    return query.watch().map((rows) {
      return rows
          .map(
            (row) => DayCount(
              date: LocalDate.parse(row.read(journalEntries.localDate)!),
              count: row.read(journalEntries.id.count()) ?? 0,
            ),
          )
          .toList();
    });
  }

  Future<int> countEntries({bool includeDeleted = false}) async {
    final countExp = journalEntries.id.count();
    final query = selectOnly(journalEntries)..addColumns([countExp]);
    if (!includeDeleted) {
      query.where(journalEntries.deletedAt.isNull());
    }
    final row = await query.getSingle();
    return row.read(countExp) ?? 0;
  }

  Future<void> updateEntry(JournalEntriesCompanion companion) async {
    await (update(
      journalEntries,
    )..where((t) => t.id.equals(companion.id.value))).write(companion);
  }

  Future<void> insertEntry(JournalEntriesCompanion companion) async {
    await into(journalEntries).insert(companion);
  }

  Future<void> deleteEntryRow(String id) async {
    await (delete(journalEntries)..where((t) => t.id.equals(id))).go();
  }

  Future<void> deleteAllEntries() async {
    await delete(journalEntries).go();
    await delete(attachments).go();
    await delete(drafts).go();
    await delete(entryComments).go();
    await delete(entryTags).go();
    await delete(entryRelations).go();
    await delete(entryProperties).go();
  }

  Future<void> markDeleted(String id, int deletedAt) async {
    await (update(journalEntries)..where((t) => t.id.equals(id))).write(
      JournalEntriesCompanion(
        deletedAt: Value(deletedAt),
        updatedAt: Value(deletedAt),
      ),
    );
  }

  Future<void> restoreEntry(String id) async {
    await (update(journalEntries)..where((t) => t.id.equals(id))).write(
      const JournalEntriesCompanion(deletedAt: Value(null)),
    );
  }

  /// Live rows with no title and no body — candidates for the empty-entry sweep.
  Future<List<JournalEntryRow>> emptyEntries() {
    return (select(journalEntries)..where(
          (t) =>
              t.deletedAt.isNull() &
              t.plainText.equals('') &
              (t.title.isNull() | t.title.equals('')),
        ))
        .get();
  }

  Future<List<JournalEntryRow>> expiredDeletedEntries(int cutoffMillis) {
    return (select(journalEntries)..where(
          (t) =>
              t.deletedAt.isNotNull() &
              t.deletedAt.isSmallerThanValue(cutoffMillis),
        ))
        .get();
  }

  // ------------------------------------------------------------------ drafts

  Future<DraftRow?> draftFor(String entryId) {
    return (select(
      drafts,
    )..where((t) => t.entryId.equals(entryId))).getSingleOrNull();
  }

  Future<void> upsertDraft(DraftsCompanion companion) async {
    await into(drafts).insertOnConflictUpdate(companion);
  }

  Future<void> deleteDraft(String entryId) async {
    await (delete(drafts)..where((t) => t.entryId.equals(entryId))).go();
  }

  // ------------------------------------------------------------- attachments

  Future<void> insertAttachment(AttachmentsCompanion companion) async {
    await into(attachments).insert(companion);
  }

  Future<AttachmentRow?> attachmentById(String id) {
    return (select(
      attachments,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<AttachmentRow>> attachmentsForEntry(String entryId) {
    return (select(attachments)..where((t) => t.entryId.equals(entryId))).get();
  }

  Future<List<AttachmentRow>> allAttachments() => select(attachments).get();

  Future<void> deleteAttachmentRow(String id) async {
    await (delete(attachments)..where((t) => t.id.equals(id))).go();
  }

  Future<void> markAttachmentDeleted(String id, int deletedAt) async {
    await (update(attachments)..where((t) => t.id.equals(id))).write(
      AttachmentsCompanion(deletedAt: Value(deletedAt)),
    );
  }

  /// Entry ids that carry at least one live attachment.
  Future<Set<String>> entryIdsWithAttachments() async {
    final query = selectOnly(attachments)
      ..addColumns([attachments.entryId])
      ..where(attachments.deletedAt.isNull())
      ..groupBy([attachments.entryId]);
    final rows = await query.get();
    return <String>{
      for (final row in rows)
        if (row.read(attachments.entryId) case final id?) id,
    };
  }

  /// Entry ids that carry at least one self-comment.
  Future<Set<String>> entryIdsWithComments() async {
    final query = selectOnly(entryComments)
      ..addColumns([entryComments.entryId])
      ..groupBy([entryComments.entryId]);
    final rows = await query.get();
    return <String>{
      for (final row in rows)
        if (row.read(entryComments.entryId) case final id?) id,
    };
  }

  // ----------------------------------------------------------------- comments

  /// Self-notes on an entry, oldest first.
  Stream<List<EntryCommentRow>> watchComments(String entryId) {
    return (select(entryComments)
          ..where((t) => t.entryId.equals(entryId))
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  Stream<int> watchCommentCount(String entryId) {
    final countExp = entryComments.id.count();
    return (selectOnly(entryComments)
          ..addColumns([countExp])
          ..where(entryComments.entryId.equals(entryId)))
        .watchSingle()
        .map((row) => row.read(countExp) ?? 0);
  }

  Future<void> insertComment(EntryCommentsCompanion companion) async {
    await into(entryComments).insert(companion);
  }

  // ---------------------------------------------------------------- favorites

  Stream<List<JournalEntryRow>> watchFavorites() {
    return (select(journalEntries)
          ..where((t) => t.deletedAt.isNull() & t.favoriteAt.isNotNull())
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.favoriteAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  // --------------------------------------------------------------------- tags

  /// All tags with their live-entry counts, most used first.
  Stream<List<({TagRow tag, int count})>> watchTagsWithCounts() {
    final countExp = journalEntries.id.count();
    final query = select(tags).join([
      leftOuterJoin(entryTags, entryTags.tagId.equalsExp(tags.id)),
      leftOuterJoin(
        journalEntries,
        journalEntries.id.equalsExp(entryTags.entryId) &
            journalEntries.deletedAt.isNull(),
      ),
    ])
      ..addColumns([countExp])
      ..groupBy([tags.id])
      ..orderBy([OrderingTerm(expression: countExp, mode: OrderingMode.desc)]);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) => (
              tag: row.readTable(tags),
              count: row.read(countExp) ?? 0,
            ),
          )
          .toList(growable: false),
    );
  }

  Stream<List<TagRow>> watchTagsForEntry(String entryId) {
    final query = select(tags).join([
      innerJoin(entryTags, entryTags.tagId.equalsExp(tags.id)),
    ])
      ..where(entryTags.entryId.equals(entryId))
      ..orderBy([OrderingTerm(expression: tags.createdAt)]);
    return query.watch().map(
      (rows) => rows.map((row) => row.readTable(tags)).toList(growable: false),
    );
  }

  Stream<List<JournalEntryRow>> watchEntriesByTag(String tagId) {
    final query = select(journalEntries).join([
      innerJoin(entryTags, entryTags.entryId.equalsExp(journalEntries.id)),
    ])
      ..where(entryTags.tagId.equals(tagId) & journalEntries.deletedAt.isNull())
      ..orderBy([
        OrderingTerm(
          expression: journalEntries.localDate,
          mode: OrderingMode.desc,
        ),
        OrderingTerm(
          expression: journalEntries.createdAt,
          mode: OrderingMode.desc,
        ),
      ]);
    return query.watch().map(
      (rows) =>
          rows.map((row) => row.readTable(journalEntries)).toList(growable: false),
    );
  }

  Future<TagRow?> tagByName(String name) {
    return (select(tags)..where((t) => t.name.equals(name))).getSingleOrNull();
  }

  Future<TagRow?> tagById(String id) {
    return (select(tags)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<List<TagRow>> allTags() => select(tags).get();

  Future<void> insertTag(TagsCompanion companion) async {
    await into(tags).insert(companion);
  }

  Future<void> renameTagRow(String id, String name) async {
    await (update(tags)..where((t) => t.id.equals(id))).write(
      TagsCompanion(name: Value(name)),
    );
  }

  Future<void> deleteTagRow(String id) async {
    await (delete(tags)..where((t) => t.id.equals(id))).go();
  }

  Future<void> replaceEntryTags(String entryId, List<String> tagIds) async {
    await (delete(entryTags)..where((t) => t.entryId.equals(entryId))).go();
    for (final tagId in tagIds) {
      await into(entryTags).insert(
        EntryTagsCompanion.insert(entryId: entryId, tagId: tagId),
      );
    }
  }

  Future<List<EntryTagRow>> allEntryTags() => select(entryTags).get();

  Future<void> deleteAllTags() async {
    await delete(entryTags).go();
    await delete(tags).go();
  }

  /// Entry ids carrying a given tag, for search narrowing.
  Future<Set<String>> entryIdsWithTag(String tagId) async {
    final query = selectOnly(entryTags)
      ..addColumns([entryTags.entryId])
      ..where(entryTags.tagId.equals(tagId));
    final rows = await query.get();
    return <String>{
      for (final row in rows)
        if (row.read(entryTags.entryId) case final id?) id,
    };
  }

  Stream<List<JournalEntryRow>> watchRelatedEntries(String sourceId) {
    final query = select(journalEntries).join([
      innerJoin(
        entryRelations,
        entryRelations.targetId.equalsExp(journalEntries.id),
      ),
    ])
      ..where(
        entryRelations.sourceId.equals(sourceId) &
            journalEntries.deletedAt.isNull(),
      )
      ..orderBy([
        OrderingTerm(
          expression: journalEntries.localDate,
          mode: OrderingMode.desc,
        ),
      ]);
    return query.watch().map(
      (rows) => rows.map((row) => row.readTable(journalEntries)).toList(),
    );
  }

  Stream<Set<String>> watchRelatedIds(String sourceId) {
    return (select(entryRelations)..where(
      (t) => t.sourceId.equals(sourceId),
    )).watch().map(
      (rows) => rows.map((row) => row.targetId).toSet(),
    );
  }

  Future<void> setEntryRelation(
    String sourceId,
    String targetId,
    bool linked,
  ) async {
    if (linked) {
      await into(entryRelations).insert(
        EntryRelationsCompanion.insert(
          sourceId: sourceId,
          targetId: targetId,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    } else {
      await (delete(entryRelations)..where(
        (t) => t.sourceId.equals(sourceId) & t.targetId.equals(targetId),
      )).go();
    }
  }

  Stream<List<EntryPropertyRow>> watchEntryProperties(String entryId) {
    return (select(entryProperties)..where(
      (t) => t.entryId.equals(entryId),
    )).watch();
  }

  Future<void> setEntryProperty(String entryId, String key, String value) async {
    await into(entryProperties).insert(
      EntryPropertiesCompanion.insert(entryId: entryId, key: key, value: value),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<void> deleteEntryProperty(String entryId, String key) async {
    await (delete(entryProperties)..where(
      (t) => t.entryId.equals(entryId) & t.key.equals(key),
    )).go();
  }

  Stream<List<EntryTemplateRow>> watchEntryTemplates() {
    return (select(entryTemplates)..orderBy([
      (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
    ])).watch();
  }

  Future<void> insertEntryTemplate(EntryTemplatesCompanion companion) async {
    await into(entryTemplates).insert(companion);
  }

  Future<List<EntryRelationRow>> allEntryRelations() =>
      select(entryRelations).get();

  Future<List<EntryPropertyRow>> allEntryProperties() =>
      select(entryProperties).get();

  Future<List<EntryTemplateRow>> allEntryTemplates() =>
      select(entryTemplates).get();

  Future<void> insertEntryRelation(EntryRelationsCompanion companion) async {
    await into(entryRelations).insert(companion);
  }

  Future<void> insertEntryProperty(EntryPropertiesCompanion companion) async {
    await into(entryProperties).insert(companion);
  }

  Future<void> deleteAllEntryTemplates() => delete(entryTemplates).go();

  Future<void> restoreEntryTemplate(EntryTemplatesCompanion companion) async {
    await into(entryTemplates).insert(companion, mode: InsertMode.insertOrReplace);
  }
}
