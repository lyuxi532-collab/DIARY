import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/icons.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/di.dart';
import '../../../../core/errors/result.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/dialogs.dart';
import '../../../../shared/widgets/label_text_field.dart';
import '../../domain/journal_tag.dart';
import '../providers/journal_providers.dart';

/// Tag membership editor for one entry: check tags off/on, create inline.
Future<void> showTagPickerSheet(
  BuildContext context,
  WidgetRef ref,
  String entryId,
) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.palette.bgPrimary,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: _TagPickerSheet(entryId: entryId),
    ),
  );
}

class _TagPickerSheet extends ConsumerStatefulWidget {
  const _TagPickerSheet({required this.entryId});

  final String entryId;

  @override
  ConsumerState<_TagPickerSheet> createState() => _TagPickerSheetState();
}

class _TagPickerSheetState extends ConsumerState<_TagPickerSheet> {
  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFocus = FocusNode();

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      return;
    }
    final created = await ref.read(journalRepositoryProvider).createTag(name);
    if (!mounted) {
      return;
    }
    if (created case Ok(:final value)) {
      _nameController.clear();
      await _toggle(value, true);
    } else {
      showAppSnackBar(context, context.l10n.errorPersist);
    }
  }

  Future<void> _toggle(JournalTag tag, bool selected) async {
    final current =
        ref.read(entryTagsProvider(widget.entryId)).value ?? const [];
    final ids = <String>[
      for (final existing in current)
        if (existing.id != tag.id) existing.id,
      if (selected) tag.id,
    ];
    final result = await ref
        .read(journalRepositoryProvider)
        .setEntryTags(widget.entryId, ids);
    if (mounted && result is Err) {
      showAppSnackBar(context, context.l10n.errorPersist);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final tags = ref.watch(tagsProvider).value ?? const <JournalTag>[];
    final selected =
        ref.watch(entryTagsProvider(widget.entryId)).value ?? const [];
    final selectedIds = selected.map((tag) => tag.id).toSet();

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageInset,
                AppSpacing.s4,
                AppSpacing.pageInset,
                AppSpacing.s2,
              ),
              child: Text(
                l10n.tagsSheetTitle,
                style: text.card.copyWith(color: palette.textPrimary),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageInset,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: LabelTextField(
                      controller: _nameController,
                      focusNode: _nameFocus,
                      label: l10n.tagsCreateHint,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _create(),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s2),
                  IconButton(
                    icon: Icon(AppIcons.add, color: palette.textPrimary),
                    tooltip: l10n.tagsCreate,
                    onPressed: _create,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            Flexible(
              child: tags.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.pageInset),
                      child: Text(
                        l10n.tagsEmpty,
                        style: text.caption.copyWith(color: palette.textMuted),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: tags.length,
                      itemBuilder: (context, index) {
                        final tag = tags[index];
                        final isSelected = selectedIds.contains(tag.id);
                        return InkWell(
                          onTap: () => _toggle(tag, !isSelected),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.pageInset,
                              vertical: AppSpacing.s3,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  AppIcons.tag,
                                  size: 18,
                                  color: palette.textSecondary,
                                ),
                                const SizedBox(width: AppSpacing.s3),
                                Expanded(
                                  child: Text(
                                    tag.name,
                                    style: text.body.copyWith(
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    AppIcons.check,
                                    size: 18,
                                    color: palette.textPrimary,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Single-select variant used by the search filter.
Future<JournalTag?> pickTagFilter(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<JournalTag>(
    context: context,
    backgroundColor: context.palette.bgPrimary,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final tags = ref.watch(tagsProvider).value ?? const <JournalTag>[];
        final palette = context.palette;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.s4,
                  AppSpacing.pageInset,
                  AppSpacing.s2,
                ),
                child: Text(
                  context.l10n.tagsFilterTitle,
                  style: context.text.card.copyWith(color: palette.textPrimary),
                ),
              ),
              ListTile(
                leading: Icon(AppIcons.tag, color: palette.textSecondary),
                title: Text(context.l10n.searchFilterAll),
                onTap: () => Navigator.of(sheetContext).pop(),
              ),
              for (final tag in tags)
                InkWell(
                  onTap: () => Navigator.of(sheetContext).pop(tag),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.pageInset,
                      vertical: AppSpacing.s3,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          AppIcons.tag,
                          size: 18,
                          color: palette.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.s3),
                        Expanded(
                          child: Text(
                            tag.name,
                            style: context.text.body.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${tag.entryCount}',
                          style: context.text.caption.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (tags.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.pageInset),
                  child: Text(
                    context.l10n.tagsEmpty,
                    style: context.text.caption.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}
