import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pagelog/core/design_system/icons.dart';
import 'package:pagelog/core/design_system/theme.dart';
import 'package:pagelog/shared/widgets/app_search_field.dart';
import 'package:pagelog/shared/widgets/label_text_field.dart';

Widget _host(Widget child) {
  return MaterialApp(
    theme: buildAppTheme(palette: AppPalette.light, bodySize: 16),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(24), child: child),
    ),
  );
}

void main() {
  testWidgets('search expands, receives focus, and reports typed text', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    String? query;

    await tester.pumpWidget(
      _host(
        AppExpandableSearch(
          controller: controller,
          focusNode: focus,
          hintText: '搜索日记',
          onChanged: (value) => query = value,
          onSubmitted: (_) {},
        ),
      ),
    );

    expect(find.byType(EditableText), findsNothing);
    await tester.tap(find.byIcon(AppIcons.search));
    await tester.pumpAndSettle();

    expect(focus.hasFocus, isTrue);
    expect(find.byType(EditableText), findsOneWidget);
    await tester.enterText(find.byType(EditableText), '雨天');
    expect(query, '雨天');
    expect(controller.text, '雨天');
  });

  testWidgets('Escape clears an expanded search and returns it to an icon', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    var cleared = false;

    await tester.pumpWidget(
      _host(
        AppExpandableSearch(
          controller: controller,
          focusNode: focus,
          hintText: '搜索日记',
          initiallyExpanded: true,
          onChanged: (_) => cleared = true,
          onSubmitted: (_) {},
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), '旧内容');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(controller.text, isEmpty);
    expect(cleared, isTrue);
    expect(focus.hasFocus, isFalse);
    expect(find.byType(EditableText), findsNothing);
    expect(find.byIcon(AppIcons.search), findsOneWidget);
  });

  testWidgets('existing search text opens expanded without losing the query', (
    tester,
  ) async {
    final controller = TextEditingController(text: '保留的搜索');
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);

    await tester.pumpWidget(
      _host(
        AppExpandableSearch(
          controller: controller,
          focusNode: focus,
          hintText: '搜索日记',
          onChanged: (_) {},
          onSubmitted: (_) {},
        ),
      ),
    );

    expect(find.byType(EditableText), findsOneWidget);
    expect(controller.text, '保留的搜索');
    expect(find.text('保留的搜索'), findsOneWidget);
  });

  testWidgets('label floats on focus and stays raised for nonempty text', (
    tester,
  ) async {
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);

    await tester.pumpWidget(
      _host(
        LabelTextField(controller: controller, focusNode: focus, label: '标签名称'),
      ),
    );
    final label = find.text('标签名称');
    expect(DefaultTextStyle.of(tester.element(label)).style.fontSize, 16);

    await tester.tap(find.byType(EditableText));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    expect(DefaultTextStyle.of(tester.element(label)).style.fontSize, 12);

    await tester.enterText(find.byType(EditableText), '工作');
    focus.unfocus();
    await tester.pumpAndSettle();
    expect(DefaultTextStyle.of(tester.element(label)).style.fontSize, 12);

    controller.clear();
    await tester.pumpAndSettle();
    expect(DefaultTextStyle.of(tester.element(label)).style.fontSize, 16);
  });
}
