import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:pagelog/core/database/app_database.dart';
import 'package:pagelog/core/design_system/theme.dart';
import 'package:pagelog/core/design_system/forui_theme.dart';
import 'package:pagelog/core/di.dart';
import 'package:pagelog/core/errors/result.dart';
import 'package:pagelog/core/providers.dart';
import 'package:pagelog/core/storage/attachment_store.dart';
import 'package:pagelog/core/utils/clock.dart';
import 'package:pagelog/core/utils/local_date.dart';
import 'package:pagelog/features/editor/presentation/editor_screen.dart';
import 'package:pagelog/features/journal/data/journal_repository.dart';
import 'package:pagelog/l10n/l10n.dart';
import 'package:uuid/uuid.dart';

class _ControlledSaveRepository extends JournalRepository {
  _ControlledSaveRepository({
    required super.db,
    required super.clock,
    required super.attachments,
    required super.deviceId,
    required super.uuid,
  });

  Completer<void>? _firstSaveGate;
  int saveCalls = 0;
  bool delayFirstSave = false;

  @override
  Future<Result<void>> save({
    required String id,
    required String? title,
    required String contentDelta,
    required String plainText,
  }) {
    saveCalls++;
    if (delayFirstSave && saveCalls == 1) {
      final gate = Completer<void>();
      _firstSaveGate = gate;
      return gate.future.then(
        (_) => super.save(
          id: id,
          title: title,
          contentDelta: contentDelta,
          plainText: plainText,
        ),
      );
    }
    return super.save(
      id: id,
      title: title,
      contentDelta: contentDelta,
      plainText: plainText,
    );
  }

  void completeFirstSave() => _firstSaveGate!.complete();
}

void main() {
  late AppDatabase database;
  late _ControlledSaveRepository repository;
  late GoRouter router;
  late String entryId;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = _ControlledSaveRepository(
      db: database,
      clock: FixedClock(DateTime.utc(2026, 11, 29, 10)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );
    final created = await repository.create(date: const LocalDate(2026, 11, 29));
    entryId = created.valueOrNull!.id;
    await repository.save(
      id: entryId,
      title: '初始标题',
      contentDelta: '[{"insert":"正文\\n"}]',
      plainText: '正文',
    );
    repository.saveCalls = 0;
    repository.delayFirstSave = true;
    router = GoRouter(
      initialLocation: '/entry/$entryId/edit',
      routes: [
        GoRoute(
          path: '/entry/:id/edit',
          builder: (_, state) => EditorScreen(entryId: state.pathParameters['id']!),
        ),
      ],
    );
  });

  tearDown(() async {
    router.dispose();
    await database.close();
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    await tester.pump();
  }

  Future<void> pumpEditor(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          journalRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(
          theme: buildAppTheme(palette: AppPalette.dark, bodySize: 16),
          locale: const Locale('zh'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => FTheme(
            data: buildForuiTheme(AppPalette.dark),
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> disposeEditor(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('typing during a save schedules another save', (tester) async {
    await pumpEditor(tester);
    final title = find.byType(TextField).first;

    await tester.enterText(title, '第一次修改');
    await tester.pump(const Duration(milliseconds: 750));
    expect(repository.saveCalls, 1);

    await tester.enterText(title, '第二次修改');
    await tester.pump(const Duration(milliseconds: 750));
    repository.completeFirstSave();
    await settle(tester);

    expect(repository.saveCalls, 2);
    expect((await repository.findById(entryId))!.title, '第二次修改');
    await disposeEditor(tester);
  });

  testWidgets('a title-only draft difference still offers recovery', (tester) async {
    final entry = (await repository.findById(entryId))!;
    await database.upsertDraft(
      DraftsCompanion.insert(
        entryId: entryId,
        contentDelta: entry.contentDelta,
        title: const Value('未保存的标题'),
        baseRevision: entry.revision,
        savedAt: DateTime.utc(2026, 11, 29, 11).millisecondsSinceEpoch,
      ),
    );

    await pumpEditor(tester);
    expect(find.text('发现未保存的内容'), findsOneWidget);
    await tester.tap(find.text('恢复'));
    await settle(tester);
    expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, '未保存的标题');
    await disposeEditor(tester);
  });
}
