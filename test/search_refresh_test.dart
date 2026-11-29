import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagelog/core/database/app_database.dart';
import 'package:pagelog/core/di.dart';
import 'package:pagelog/core/storage/attachment_store.dart';
import 'package:pagelog/core/utils/clock.dart';
import 'package:pagelog/features/journal/data/journal_repository.dart';
import 'package:pagelog/features/search/presentation/search_screen.dart';
import 'package:uuid/uuid.dart';

void main() {
  testWidgets('search results refresh when a matching entry changes', (tester) async {
    final database = AppDatabase(NativeDatabase.memory());
    final repository = JournalRepository(
      db: database,
      clock: FixedClock(DateTime.utc(2026, 11, 29, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );
    final container = ProviderContainer(
      overrides: [journalRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    addTearDown(database.close);

    final created = await repository.create();
    final id = created.valueOrNull!.id;
    await repository.save(
      id: id,
      title: null,
      contentDelta: '[{"insert":"唯一的搜索词\\n"}]',
      plainText: '唯一的搜索词',
    );

    final notifier = container.read(searchProvider.notifier);
    notifier.updateQuery('搜索词');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(container.read(searchProvider).results.single.id, id);

    await repository.softDelete(id);
    await tester.pumpAndSettle();
    expect(container.read(searchProvider).status, SearchStatus.empty);
    expect(container.read(searchProvider).results, isEmpty);
  });
}
