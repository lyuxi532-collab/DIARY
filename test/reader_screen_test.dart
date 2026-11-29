import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pagelog/core/database/app_database.dart';
import 'package:pagelog/core/design_system/theme.dart';
import 'package:pagelog/core/di.dart';
import 'package:pagelog/core/storage/attachment_store.dart';
import 'package:pagelog/core/utils/clock.dart';
import 'package:pagelog/core/utils/local_date.dart';
import 'package:pagelog/features/journal/data/journal_repository.dart';
import 'package:pagelog/features/journal/domain/journal_entry.dart';
import 'package:pagelog/features/reader/presentation/reader_screen.dart';
import 'package:pagelog/l10n/l10n.dart';
import 'package:uuid/uuid.dart';

void main() {
  late AppDatabase database;
  late JournalRepository repository;
  late JournalEntry entry;
  late GoRouter router;

  setUp(() async {
    database = AppDatabase(NativeDatabase.memory());
    repository = JournalRepository(
      db: database,
      clock: FixedClock(DateTime.utc(2026, 7, 19, 3)),
      attachments: AttachmentStore(uuid: const Uuid()),
      deviceId: () async => 'test-device',
      uuid: const Uuid(),
    );
    final created = await repository.create(date: const LocalDate(2026, 7, 19));
    entry = created.valueOrNull!;
    await repository.save(
      id: entry.id,
      title: null,
      contentDelta: '[{"insert":"明天专注一小时。明天计时。\\n"}]',
      plainText: '明天专注一小时。明天计时。\n',
    );
    router = GoRouter(
      initialLocation: '/entry/${entry.id}',
      routes: [
        GoRoute(
          path: '/entry/:id',
          builder: (_, state) =>
              ReaderScreen(entryId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/entry/:id/edit',
          builder: (_, _) => const Scaffold(body: Text('editor-route')),
        ),
      ],
    );
  });

  tearDown(() async {
    router.dispose();
    await database.close();
  });

  Future<void> pumpReader(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [journalRepositoryProvider.overrideWithValue(repository)],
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
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> disposeReader(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('reader shows only edit, relations and comments actions', (
    tester,
  ) async {
    await pumpReader(tester);

    expect(find.byKey(const Key('reader-action-edit')), findsOneWidget);
    expect(find.byKey(const Key('reader-action-relations')), findsOneWidget);
    expect(find.byKey(const Key('reader-action-comments')), findsOneWidget);
    expect(find.text('上一篇'), findsNothing);
    expect(find.text('下一篇'), findsNothing);
    await disposeReader(tester);
  });

  testWidgets('reader search pops up, finds local matches, and closes', (
    tester,
  ) async {
    await pumpReader(tester);
    expect(find.byKey(const Key('reader-search-panel')), findsNothing);

    await tester.tap(find.byKey(const Key('reader-search-button')));
    await tester.pumpAndSettle();
    final input = find.byKey(const Key('reader-search-input'));
    expect(input, findsOneWidget);
    expect(tester.widget<TextField>(input).autofocus, isTrue);

    final controller = tester.widget<TextField>(input).controller!;
    await tester.enterText(input, '明天');
    await tester.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reader-search-next')));
    await tester.pumpAndSettle();
    expect(find.text('2/2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reader-search-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reader-search-panel')), findsNothing);
    expect(controller.text, isEmpty);
    await disposeReader(tester);
  });

  testWidgets('reader search includes title matches before body matches', (
    tester,
  ) async {
    final current = (await repository.findById(entry.id))!;
    await repository.save(
      id: entry.id,
      title: '明天计划',
      contentDelta: current.contentDelta,
      plainText: current.plainText,
    );
    await pumpReader(tester);

    await tester.tap(find.byKey(const Key('reader-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('reader-search-input')),
      '明天',
    );
    await tester.pumpAndSettle();

    expect(find.text('1/3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reader-search-next')));
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
    await tester.tap(find.byKey(const Key('reader-search-next')));
    await tester.pumpAndSettle();
    expect(find.text('3/3'), findsOneWidget);
    await disposeReader(tester);
  });

  testWidgets('reader search finds a term that only appears in the title', (
    tester,
  ) async {
    final current = (await repository.findById(entry.id))!;
    await repository.save(
      id: entry.id,
      title: '远方灯塔',
      contentDelta: current.contentDelta,
      plainText: current.plainText,
    );
    await pumpReader(tester);

    await tester.tap(find.byKey(const Key('reader-search-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('reader-search-input')),
      '灯塔',
    );
    await tester.pumpAndSettle();

    expect(find.text('1/1'), findsOneWidget);
    await disposeReader(tester);
  });

  testWidgets('reader more menu follows the requested action order', (
    tester,
  ) async {
    await pumpReader(tester);
    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();

    final labels = ['添加属性', '保存为模板', '标签', '关联日记', '写批注', '复制内容', '导出'];
    for (final label in labels) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('置顶'), findsNothing);
    expect(find.text('收藏'), findsNothing);
    await disposeReader(tester);
  });

  testWidgets('reader more menu expands and persists favorite changes', (
    tester,
  ) async {
    await pumpReader(tester);
    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('更多'));
    await tester.pumpAndSettle();

    expect(find.text('置顶'), findsOneWidget);
    expect(find.text('收藏'), findsOneWidget);
    expect(find.text('移入回收站'), findsOneWidget);
    await tester.tap(find.text('收藏'));
    await tester.pumpAndSettle();

    expect((await repository.findById(entry.id))!.isFavorite, isTrue);
    await disposeReader(tester);
  });

  testWidgets('reader comments action saves a note', (tester) async {
    await pumpReader(tester);
    await tester.tap(find.byKey(const Key('reader-action-comments')));
    await tester.pumpAndSettle();

    final input = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.hintText == '写给自己的一句话…',
    );
    expect(input, findsOneWidget);
    await tester.enterText(input, '这是阅读页写下的一条批注');
    await tester.tap(find.byTooltip('发送'));
    await tester.pumpAndSettle();

    expect(find.text('这是阅读页写下的一条批注'), findsOneWidget);
    await disposeReader(tester);
  });

  testWidgets('reader comments sheet scrolls with many notes and keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    for (var i = 0; i < 12; i++) {
      await repository.addComment(entryId: entry.id, content: '第 ${i + 1} 条批注');
    }
    await pumpReader(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.tap(find.byKey(const Key('reader-action-comments')));
    await tester.pumpAndSettle();

    final sheetScroll = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(SingleChildScrollView),
    );
    expect(sheetScroll, findsOneWidget);
    await tester.drag(sheetScroll, const Offset(0, -1000));
    await tester.pumpAndSettle();
    final input = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.hintText == '写给自己的一句话…',
    );
    expect(tester.takeException(), isNull);
    expect(input, findsOneWidget);
    expect(tester.getBottomLeft(input).dy, lessThanOrEqualTo(320));
    tester.view.viewInsets = FakeViewPadding.zero;
    await disposeReader(tester);
  });

  testWidgets('reader edit action opens the existing editor route', (
    tester,
  ) async {
    await pumpReader(tester);
    await tester.tap(find.byKey(const Key('reader-action-edit')));
    await tester.pumpAndSettle();
    expect(find.text('editor-route'), findsOneWidget);
    await disposeReader(tester);
  });
}
