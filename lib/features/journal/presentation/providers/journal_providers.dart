import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di.dart';
import '../../../../core/utils/local_date.dart';
import '../../domain/day_count.dart';
import '../../domain/entry_comment.dart';
import '../../domain/entry_extra.dart';
import '../../domain/journal_entry.dart';
import '../../domain/journal_tag.dart';

/// All read models are StreamProviders over the DAO so any committed write
/// re-emits automatically (house rule 5: persist, then republish).
final entriesOnDateProvider = StreamProvider.family<List<JournalEntry>, String>(
  (ref, isoDate) {
    return ref
        .watch(journalRepositoryProvider)
        .watchOnDate(LocalDate.parse(isoDate));
  },
);

final entryByIdProvider = StreamProvider.family<JournalEntry?, String>((
  ref,
  id,
) {
  return ref.watch(journalRepositoryProvider).watchEntry(id);
});

final recentEntriesProvider = StreamProvider<List<JournalEntry>>((ref) {
  return ref.watch(journalRepositoryProvider).watchRecent();
});

/// Self-notes on an entry, oldest first.
final commentsProvider = StreamProvider.family<List<EntryComment>, String>((
  ref,
  entryId,
) {
  return ref.watch(journalRepositoryProvider).watchComments(entryId);
});

final commentCountProvider = StreamProvider.family<int, String>((ref, entryId) {
  return ref.watch(journalRepositoryProvider).watchCommentCount(entryId);
});

final monthEntriesProvider =
    StreamProvider.family<List<JournalEntry>, MonthArg>((ref, arg) {
      return ref
          .watch(journalRepositoryProvider)
          .watchMonth(arg.year, arg.month);
    });

final monthCountsProvider = StreamProvider.family<List<DayCount>, MonthArg>((
  ref,
  arg,
) {
  return ref
      .watch(journalRepositoryProvider)
      .watchMonthCounts(arg.year, arg.month);
});

/// "往年的今天" — same month/day in earlier years, driven by the DAO stream so
/// it refreshes when any entry is written.
final onThisDayProvider = StreamProvider.family<List<JournalEntry>, String>((
  ref,
  isoDate,
) {
  return ref
      .watch(journalRepositoryProvider)
      .watchOnThisDay(LocalDate.parse(isoDate));
});

/// Previous / next entry for the reader's end-of-entry navigation.
final entryNeighboursProvider =
    FutureProvider.family<({JournalEntry? older, JournalEntry? newer}), String>(
      (ref, id) {
        return ref.watch(journalRepositoryProvider).neighbours(id);
      },
    );

/// Daily writing counts since a date (drawer heatmap).
final dayCountsSinceProvider = StreamProvider.family<List<DayCount>, String>((
  ref,
  sinceIso,
) {
  return ref
      .watch(journalRepositoryProvider)
      .watchDayCountsSince(LocalDate.parse(sinceIso));
});

final trashEntriesProvider = StreamProvider<List<JournalEntry>>((ref) {
  return ref.watch(journalRepositoryProvider).watchTrash();
});

/// 「第 N 天」ordinal per attribution date (design.md §4.1).
final writingDayOrdinalProvider = StreamProvider.family<int, String>((
  ref,
  isoDate,
) {
  return ref
      .watch(journalRepositoryProvider)
      .watchWritingDayOrdinal(LocalDate.parse(isoDate));
});

final archiveEntriesProvider = StreamProvider<List<JournalEntry>>((ref) {
  return ref.watch(journalRepositoryProvider).watchArchive();
});

final favoriteEntriesProvider = StreamProvider<List<JournalEntry>>((ref) {
  return ref.watch(journalRepositoryProvider).watchFavorites();
});

/// All tags with live-entry counts, most used first (drawer + management).
final tagsProvider = StreamProvider<List<JournalTag>>((ref) {
  return ref.watch(journalRepositoryProvider).watchTags();
});

final entryTagsProvider = StreamProvider.family<List<JournalTag>, String>((
  ref,
  entryId,
) {
  return ref.watch(journalRepositoryProvider).watchTagsForEntry(entryId);
});

final tagEntriesProvider = StreamProvider.family<List<JournalEntry>, String>((
  ref,
  tagId,
) {
  return ref.watch(journalRepositoryProvider).watchEntriesByTag(tagId);
});

final relatedEntriesProvider =
    StreamProvider.family<List<JournalEntry>, String>((ref, entryId) {
      return ref.watch(journalRepositoryProvider).watchRelatedEntries(entryId);
    });

final relatedIdsProvider = StreamProvider.family<Set<String>, String>((
  ref,
  entryId,
) {
  return ref.watch(journalRepositoryProvider).watchRelatedIds(entryId);
});

final entryPropertiesProvider =
    StreamProvider.family<List<EntryProperty>, String>((ref, entryId) {
      return ref.watch(journalRepositoryProvider).watchEntryProperties(entryId);
    });

final entryTemplatesProvider = StreamProvider<List<EntryTemplate>>((ref) {
  return ref.watch(journalRepositoryProvider).watchEntryTemplates();
});

final entryCountProvider = FutureProvider<int>((ref) {
  // Re-count whenever the entry tables change.
  ref.watch(recentEntriesProvider);
  return ref.watch(journalRepositoryProvider).countEntries();
});

@immutable
class MonthArg {
  const MonthArg(this.year, this.month);

  final int year;
  final int month;

  @override
  bool operator ==(Object other) =>
      other is MonthArg && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);
}
