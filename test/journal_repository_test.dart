import 'dart:io';

import 'package:pagelog/core/storage/backup_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagelog/core/database/app_database.dart';
import 'package:pagelog/core/storage/attachment_store.dart';
import 'package:pagelog/core/utils/clock.dart';
import 'package:pagelog/core/utils/local_date.dart';
import 'package:pagelog/features/journal/data/journal_repository.dart';
import 'package:uuid/uuid.dart';

void main() {
  test('repository create + save round-trip on a real database', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final clock = FixedClock(DateTime.utc(2026, 11, 27, 10));
    final repository = JournalRepository(
      db: db,
      clock: clock,
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );

    final created = await repository.create(
      date: const LocalDate(2026, 11, 27),
    );
    expect(created.isOk, isTrue);
    final entry = created.valueOrNull!;

    final saved = await repository.save(
      id: entry.id,
      title: '清晨',
      contentDelta: '[{"insert":"六点半醒。\\n"}]',
      plainText: '六点半醒。',
    );
    expect(saved.isOk, isTrue);

    final reloaded = await repository.findById(entry.id);
    expect(reloaded!.title, '清晨');
    expect(reloaded.revision, 2);
    expect(reloaded.plainText, '六点半醒。');

    final found = await repository.search('六点半');
    expect(found.isOk, isTrue);
    expect(found.valueOrNull!.length, 1);

    final missing = await repository.search('咖啡');
    expect(missing.valueOrNull, isEmpty);
  });

  test('soft delete hides entries from lists and search', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = JournalRepository(
      db: db,
      clock: FixedClock(DateTime.utc(2026, 11, 27, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );

    final created = await repository.create(
      date: const LocalDate(2026, 11, 27),
    );
    final entry = created.valueOrNull!;
    await repository.save(
      id: entry.id,
      title: null,
      contentDelta: '[{"insert":"雨\\n"}]',
      plainText: '雨',
    );
    await repository.softDelete(entry.id);

    expect(await repository.search('雨'), isA<Object>());
    final results = await repository.search('雨');
    expect(results.valueOrNull, isEmpty);
    expect(await repository.countEntries(), 0);
    expect((await repository.watchTrash().first).length, 1);

    await repository.restore(entry.id);
    expect(await repository.countEntries(), 1);
  });

  test('on-this-day only returns earlier years, never today', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = JournalRepository(
      db: db,
      clock: FixedClock(DateTime.utc(2026, 11, 27, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );

    for (final date in [
      const LocalDate(2024, 11, 27),
      const LocalDate(2025, 11, 27),
      const LocalDate(2026, 11, 27),
      const LocalDate(2025, 11, 26),
    ]) {
      final created = await repository.create(date: date);
      await repository.save(
        id: created.valueOrNull!.id,
        title: date.toIso(),
        contentDelta: '[{"insert":"x\\n"}]',
        plainText: 'x',
      );
    }

    final memories = await repository
        .watchOnThisDay(const LocalDate(2026, 11, 27))
        .first;
    expect(memories.length, 2);
    expect(memories.map((entry) => entry.localDate.year), <int>[2025, 2024]);
  });

  test('neighbours walk the timeline in reading order', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = JournalRepository(
      db: db,
      clock: FixedClock(DateTime.utc(2026, 11, 27, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );

    final dates = <LocalDate>[
      const LocalDate(2026, 11, 25),
      const LocalDate(2026, 11, 26),
      const LocalDate(2026, 11, 27),
    ];
    final ids = <String>[];
    for (final date in dates) {
      final created = await repository.create(date: date);
      ids.add(created.valueOrNull!.id);
    }

    final middle = await repository.neighbours(ids[1]);
    expect(middle.older?.localDate, dates[0]);
    expect(middle.newer?.localDate, dates[2]);

    final first = await repository.neighbours(ids[0]);
    expect(first.older, isNull);
    expect(first.newer?.localDate, dates[1]);

    final last = await repository.neighbours(ids[2]);
    expect(last.newer, isNull);
  });

  test('an untouched new entry is removed instead of saved', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = JournalRepository(
      db: db,
      clock: FixedClock(DateTime.utc(2026, 11, 27, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );

    final created = await repository.create(
      date: const LocalDate(2026, 11, 27),
    );
    final id = created.valueOrNull!.id;
    expect(await repository.countEntries(), 1);

    final purged = await repository.purgeIfEmpty(id);
    expect(purged.valueOrNull, isTrue);
    expect(await repository.countEntries(), 0);

    final second = await repository.create(date: const LocalDate(2026, 11, 27));
    final secondId = second.valueOrNull!.id;
    await repository.save(
      id: secondId,
      title: null,
      contentDelta: '[{"insert":"一句话\\n"}]',
      plainText: '一句话',
    );
    final kept = await repository.purgeIfEmpty(secondId);
    expect(kept.valueOrNull, isFalse);
    expect(await repository.countEntries(), 1);
  });

  test('the sample file imports into the real database', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = JournalRepository(
      db: db,
      clock: FixedClock(DateTime.utc(2026, 11, 27, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );
    final service = BackupService(
      repository: repository,
      attachments: AttachmentStore(uuid: const Uuid()),
      clock: FixedClock(DateTime.utc(2026, 11, 27, 10)),
    );

    final file = File('samples/示例日记.json');
    expect(await file.exists(), isTrue, reason: 'sample file must ship');

    final imported = await service.importFiles(<File>[file]);
    expect(imported.isOk, isTrue);
    expect(imported.valueOrNull, 15);
    expect(await repository.countEntries(), 15);

    final memories = await repository
        .watchOnThisDay(const LocalDate(2026, 11, 27))
        .first;
    expect(memories.map((entry) => entry.localDate.year), contains(2025));
  });

  test('第 N 天 ordinal counts distinct writing days, deletes excluded', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final repository = JournalRepository(
      db: db,
      clock: FixedClock(DateTime.utc(2026, 11, 27, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );

    final d1 = const LocalDate(2026, 11, 25);
    final d2 = const LocalDate(2026, 11, 26);
    final d3 = const LocalDate(2026, 11, 27);
    await repository.create(date: d1);
    await repository.create(date: d1); // same day: DISTINCT counts it once
    await repository.create(date: d2);
    final third = (await repository.create(date: d3)).valueOrNull!;

    expect(await repository.watchWritingDayOrdinal(d1).first, 1);
    expect(await repository.watchWritingDayOrdinal(d2).first, 2);
    expect(await repository.watchWritingDayOrdinal(d3).first, 3);

    await repository.softDelete(third.id);
    expect(await repository.watchWritingDayOrdinal(d3).first, 2);
  });
}
