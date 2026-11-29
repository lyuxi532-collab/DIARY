import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/icons.dart';
import '../../../core/design_system/radius.dart';
import '../../../core/design_system/spacing.dart';
import '../../../core/design_system/theme.dart';
import '../../../core/di.dart';
import '../../../core/errors/result.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/dialogs.dart';
import '../../../shared/widgets/app_bar_large_title.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/label_text_field.dart';
import 'providers/journal_providers.dart';
import 'widgets/entry_actions.dart';
import 'widgets/entry_tiles.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final entries = ref.watch(favoriteEntriesProvider);
    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.previous,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred(l10n.favoritesTitle),
      ),
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => AppErrorState(
          title: l10n.errorUnknown,
          body: l10n.errorPersist,
          retryLabel: l10n.actionRetry,
          onRetry: () => ref.invalidate(favoriteEntriesProvider),
        ),
        data: (items) => items.isEmpty
            ? AppEmptyState(title: l10n.favoritesEmptyTitle)
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.s2,
                  AppSpacing.pageInset,
                  AppSpacing.s6,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final entry = items[index];
                  return EntryRowTile(
                    entry: entry,
                    onTap: () => context.push('/entry/${entry.id}'),
                    onLongPress: (position) => showEntryActions(
                      context,
                      ref,
                      entry,
                      position: position,
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class TagsScreen extends ConsumerStatefulWidget {
  const TagsScreen({super.key});

  @override
  ConsumerState<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends ConsumerState<TagsScreen> {
  final TextEditingController _search = TextEditingController();
  final TextEditingController _create = TextEditingController();
  final FocusNode _createFocus = FocusNode();

  @override
  void dispose() {
    _search.dispose();
    _create.dispose();
    _createFocus.dispose();
    super.dispose();
  }

  Future<void> _createTag() async {
    final name = _create.text.trim();
    if (name.isEmpty) {
      return;
    }
    final result = await ref.read(journalRepositoryProvider).createTag(name);
    if (!mounted) {
      return;
    }
    if (result case Ok()) {
      _create.clear();
    } else {
      showAppSnackBar(context, context.l10n.errorPersist);
    }
  }

  Future<void> _rename(String id, String current) async {
    final controller = TextEditingController(text: current);
    final focus = FocusNode();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: dialogContext.palette.bgPrimary,
        title: Text(dialogContext.l10n.tagsRename),
        content: LabelTextField(
          controller: controller,
          focusNode: focus,
          label: dialogContext.l10n.tagsRename,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.l10n.actionCancel),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(dialogContext.l10n.actionSave),
          ),
        ],
      ),
    );
    controller.dispose();
    focus.dispose();
    if (name == null || name.isEmpty || !mounted) {
      return;
    }
    final result = await ref
        .read(journalRepositoryProvider)
        .renameTag(id, name);
    if (mounted && result is Err) {
      showAppSnackBar(context, context.l10n.errorPersist);
    }
  }

  Future<void> _delete(String id) async {
    final l10n = context.l10n;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.tagsDeleteTitle,
      body: l10n.tagsDeleteBody,
      confirmLabel: l10n.actionDelete,
      cancelLabel: l10n.actionCancel,
      destructive: true,
    );
    if (!confirmed || !mounted) {
      return;
    }
    final result = await ref.read(journalRepositoryProvider).deleteTag(id);
    if (mounted && result is Err) {
      showAppSnackBar(context, l10n.errorPersist);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = context.palette;
    final text = context.text;
    final all = ref.watch(tagsProvider).value ?? const [];
    final query = _search.text.trim().toLowerCase();
    final tags = all
        .where((tag) => tag.name.toLowerCase().contains(query))
        .toList();
    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.previous,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred(l10n.tagsTitle),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageInset,
            AppSpacing.s2,
            AppSpacing.pageInset,
            AppSpacing.s6,
          ),
          children: [
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              style: text.body.copyWith(color: palette.textPrimary),
              decoration: InputDecoration(
                hintText: l10n.tagsSearchHint,
                prefixIcon: Icon(AppIcons.search, color: palette.textSecondary),
                filled: true,
                fillColor: palette.bgSurface,
                border: OutlineInputBorder(
                  borderRadius: AppRadius.all8,
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s2),
            Row(
              children: [
                Expanded(
                  child: LabelTextField(
                    controller: _create,
                    focusNode: _createFocus,
                    label: l10n.tagsCreateHint,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _createTag(),
                  ),
                ),
                const SizedBox(width: AppSpacing.s2),
                AppButton(
                  label: l10n.tagsCreate,
                  variant: AppButtonVariant.primary,
                  onPressed: _createTag,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s3),
            if (tags.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s5),
                child: Text(
                  l10n.tagsEmpty,
                  style: text.small.copyWith(color: palette.textMuted),
                ),
              ),
            for (final tag in tags)
              InkWell(
                onTap: () => context.push('/tag/${tag.id}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s1,
                    vertical: AppSpacing.s3,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        AppIcons.tag,
                        size: 20,
                        color: palette.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.s3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tag.name,
                              style: text.body.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                            Text(
                              l10n.entryCount(tag.entryCount),
                              style: text.caption.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.tagsRename,
                        onPressed: () => _rename(tag.id, tag.name),
                        icon: Icon(AppIcons.edit, color: palette.textSecondary),
                      ),
                      IconButton(
                        tooltip: l10n.actionDelete,
                        onPressed: () => _delete(tag.id),
                        icon: Icon(
                          AppIcons.trash,
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TagDetailScreen extends ConsumerWidget {
  const TagDetailScreen({required this.tagId, super.key});

  final String tagId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tags = ref.watch(tagsProvider).value ?? const [];
    final tag = tags.where((item) => item.id == tagId).firstOrNull;
    final entries = ref.watch(tagEntriesProvider(tagId));
    return Scaffold(
      appBar: AppBar(
        leading: AppIconButton(
          icon: AppIcons.previous,
          semanticLabel: l10n.actionBack,
          onPressed: () => context.pop(),
        ),
        leadingWidth: 48,
        toolbarHeight: 48,
        bottom: AppBarLargeTitle.preferred(
          tag == null ? l10n.tagsTitle : '# ${tag.name}',
        ),
      ),
      body: entries.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => AppErrorState(
          title: l10n.errorUnknown,
          body: l10n.errorPersist,
          retryLabel: l10n.actionRetry,
          onRetry: () => ref.invalidate(tagEntriesProvider(tagId)),
        ),
        data: (items) => items.isEmpty
            ? AppEmptyState(title: l10n.tagsEmptyEntries)
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageInset,
                  AppSpacing.s2,
                  AppSpacing.pageInset,
                  AppSpacing.s6,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final entry = items[index];
                  return EntryRowTile(
                    entry: entry,
                    onTap: () => context.push('/entry/${entry.id}'),
                    onLongPress: (position) => showEntryActions(
                      context,
                      ref,
                      entry,
                      position: position,
                    ),
                  );
                },
              ),
      ),
    );
  }
}
