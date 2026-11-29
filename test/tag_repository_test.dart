import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagelog/core/database/app_database.dart';
import 'package:pagelog/core/storage/attachment_store.dart';
import 'package:pagelog/core/storage/backup_service.dart';
import 'package:pagelog/core/utils/clock.dart';
import 'package:pagelog/core/utils/local_date.dart';
import 'package:pagelog/features/journal/data/journal_repository.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase db;
  late JournalRepository repository;
  late BackupService service;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    final clock = FixedClock(DateTime.utc(2026, 11, 29, 10));
    repository = JournalRepository(
      db: db,
      clock: clock,
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );
    service = BackupService(
      repository: repository,
      attachments: AttachmentStore(uuid: const Uuid()),
      clock: clock,
    );
  });

  tearDown(() => db.close());

  test('tags can be created, attached, searched, renamed and deleted', () async {
    final entry = (await repository.create(
      date: const LocalDate(2026, 11, 29),
    )).valueOrNull!;
    await repository.save(
      id: entry.id,
      title: 'Tagged',
      contentDelta: '[{"insert":"hello\\n"}]',
      plainText: 'hello',
    );
    final tag = (await repository.createTag('Work')).valueOrNull!;
    await repository.setEntryTags(entry.id, [tag.id]);

    expect((await repository.watchTagsForEntry(entry.id).first).single.id, tag.id);
    expect((await repository.watchEntriesByTag(tag.id).first).single.id, entry.id);
    expect((await repository.search('hello', tagId: tag.id)).valueOrNull, hasLength(1));
    expect((await repository.watchTags().first).single.entryCount, 1);

    await repository.renameTag(tag.id, 'Focus');
    expect((await repository.watchTags().first).single.name, 'Focus');

    await repository.deleteTag(tag.id);
    expect(await repository.watchTags().first, isEmpty);
    expect(await repository.watchTagsForEntry(entry.id).first, isEmpty);
    expect(await repository.countEntries(), 1);
  });

  test('favorites are a persisted stream and can be toggled', () async {
    final entry = (await repository.create(
      date: const LocalDate(2026, 11, 29),
    )).valueOrNull!;
    await repository.save(
      id: entry.id,
      title: 'Favorite',
      contentDelta: '[{"insert":"keep\\n"}]',
      plainText: 'keep',
    );

    await repository.setFavorite(entry.id, true);
    expect((await repository.watchFavorites().first).single.id, entry.id);
    expect((await repository.findById(entry.id))!.isFavorite, isTrue);

    await repository.setFavorite(entry.id, false);
    expect(await repository.watchFavorites().first, isEmpty);
  });

  test('Markdown preflight is read-only and reports duplicate IDs', () async {
    final dir = await Directory.systemTemp.createTemp('pagelog-import-test');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/note.md');
    await file.writeAsString('# Imported\n\nBody text.\n');

    final first = await service.preflightImport([file]);
    expect(first.isOk, isTrue);
    expect(first.valueOrNull!.entryCount, 1);
    expect(await repository.countEntries(), 0);

    final committed = await service.commitImport(first.valueOrNull!);
    expect(committed.isOk, isTrue);
    expect(await repository.countEntries(), 1);

    final second = await service.preflightImport([file]);
    expect(second.valueOrNull!.conflictCount, 1);
  });
}
