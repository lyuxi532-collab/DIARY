import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pagelog/core/database/app_database.dart';
import 'package:pagelog/core/storage/attachment_store.dart';
import 'package:pagelog/core/utils/clock.dart';
import 'package:pagelog/features/journal/data/journal_repository.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase database;
  late JournalRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = JournalRepository(
      db: database,
      clock: FixedClock(DateTime.utc(2026, 11, 29, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );
  });

  tearDown(() => database.close());

  Future<String> createEntry(String title, String body) async {
    final created = await repository.create();
    final id = created.valueOrNull!.id;
    await repository.save(
      id: id,
      title: title,
      contentDelta: '[{"insert":"$body\\n"}]',
      plainText: body,
    );
    return id;
  }

  test('percent and underscore are searched as literal characters', () async {
    final percent = await createEntry('percent', '100%');
    final yuan = await createEntry('yuan', '100元');
    final underscore = await createEntry('underscore', 'a_b');
    final wildcard = await createEntry('wildcard', 'acb');

    expect((await repository.search('100%')).valueOrNull!.map((e) => e.id), [percent]);
    expect((await repository.search('a_b')).valueOrNull!.map((e) => e.id), [underscore]);
    expect((await repository.search('acb')).valueOrNull!.map((e) => e.id), [wildcard]);
    expect((await repository.search('100元')).valueOrNull!.map((e) => e.id), [yuan]);
  });

  test('title search normalizes full-width Latin like body search', () async {
    final id = await createEntry('Ｈｅｌｌｏ 世界', '正文没有那个词');

    expect((await repository.search('hello')).valueOrNull!.map((e) => e.id), [id]);
    expect((await repository.search('世界')).valueOrNull!.map((e) => e.id), [id]);
  });
}
