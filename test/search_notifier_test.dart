import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagelog/core/database/app_database.dart';
import 'package:pagelog/core/di.dart';
import 'package:pagelog/core/errors/result.dart';
import 'package:pagelog/core/storage/attachment_store.dart';
import 'package:pagelog/core/utils/clock.dart';
import 'package:pagelog/features/journal/data/journal_repository.dart';
import 'package:pagelog/features/journal/domain/journal_entry.dart';
import 'package:pagelog/features/journal/domain/journal_tag.dart';
import 'package:pagelog/features/journal/domain/search_filter.dart';
import 'package:pagelog/features/search/presentation/search_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

class _SearchCall {
  const _SearchCall(this.query, this.filter, this.tagId);

  final String query;
  final SearchFilter filter;
  final String? tagId;
}

class _ControlledSearchRepository extends JournalRepository {
  _ControlledSearchRepository({
    required super.db,
    required super.clock,
    required super.attachments,
    required super.deviceId,
    required super.uuid,
  });

  final calls = <_SearchCall>[];
  final completers = <Completer<Result<List<JournalEntry>>>>[];

  @override
  Stream<void> watchChanges() => const Stream<void>.empty();

  @override
  Future<Result<List<JournalEntry>>> search(
    String query, {
    SearchFilter filter = SearchFilter.all,
    String? tagId,
  }) {
    calls.add(_SearchCall(query, filter, tagId));
    final completer = Completer<Result<List<JournalEntry>>>();
    completers.add(completer);
    return completer.future;
  }
}

void main() {
  late AppDatabase database;
  late _ControlledSearchRepository repository;
  late ProviderContainer container;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = _ControlledSearchRepository(
      db: database,
      clock: FixedClock(DateTime.utc(2026, 11, 29, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );
    container = ProviderContainer(
      overrides: [journalRepositoryProvider.overrideWithValue(repository)],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  testWidgets('query and filter changes keep the selected tag', (tester) async {
    final notifier = container.read(searchProvider.notifier);
    const tag = JournalTag(id: 'tag-1', name: '工作');

    notifier.updateQuery('note');
    await tester.pump(const Duration(milliseconds: 250));
    repository.completers[0].complete(const Ok(<JournalEntry>[]));
    await tester.pump();

    notifier.setTag(tag);
    repository.completers[1].complete(const Ok(<JournalEntry>[]));
    await tester.pump();

    notifier.updateQuery('notebook');
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(searchProvider).tag, tag);
    repository.completers[2].complete(const Ok(<JournalEntry>[]));
    await tester.pump();

    notifier.setFilter(SearchFilter.withImages);
    expect(container.read(searchProvider).tag, tag);
    expect(repository.calls.last.filter, SearchFilter.withImages);
    expect(repository.calls.last.tagId, tag.id);
    repository.completers[3].complete(const Ok(<JournalEntry>[]));
    await tester.pump();
  });

  testWidgets('an older request cannot overwrite a newer result', (tester) async {
    final notifier = container.read(searchProvider.notifier);
    final older = (await repository.create()).valueOrNull!;
    final newer = (await repository.create()).valueOrNull!;
    await repository.save(id: older.id, title: 'older', contentDelta: '[{"insert":"older\\n"}]', plainText: 'older');
    await repository.save(id: newer.id, title: 'newer', contentDelta: '[{"insert":"newer\\n"}]', plainText: 'newer');

    notifier.updateQuery('old');
    await tester.pump(const Duration(milliseconds: 250));
    notifier.updateQuery('new');
    await tester.pump(const Duration(milliseconds: 250));

    repository.completers[1].complete(Ok(<JournalEntry>[newer]));
    await tester.pump();
    expect(container.read(searchProvider).results.single.id, newer.id);

    repository.completers[0].complete(Ok(<JournalEntry>[older]));
    await tester.pump();
    expect(container.read(searchProvider).query, 'new');
    expect(container.read(searchProvider).results.single.id, newer.id);
  });

  testWidgets('clear invalidates an in-flight request and resets filters', (tester) async {
    final notifier = container.read(searchProvider.notifier);
    const tag = JournalTag(id: 'tag-1', name: '工作');
    notifier.setTag(tag);
    notifier.setFilter(SearchFilter.withComments);
    notifier.updateQuery('pending');
    await tester.pump(const Duration(milliseconds: 250));

    notifier.clear();
    final entry = (await repository.create()).valueOrNull!;
    repository.completers.single.complete(Ok(<JournalEntry>[entry]));
    await tester.pump();

    final state = container.read(searchProvider);
    expect(state.status, SearchStatus.idle);
    expect(state.query, isEmpty);
    expect(state.results, isEmpty);
    expect(state.tag, isNull);
    expect(state.filter, SearchFilter.all);
  });
}
