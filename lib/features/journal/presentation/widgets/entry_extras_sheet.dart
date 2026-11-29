import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/icons.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/di.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/dialogs.dart';
import '../../domain/entry_extra.dart';
import '../providers/journal_providers.dart';

Future<void> saveTemplateSheet(
  BuildContext context,
  WidgetRef ref,
  String entryId,
) {
  return showAppSheet<void>(
    context,
    builder: (_) => _SaveTemplateSheet(entryId: entryId),
  );
}

class _SaveTemplateSheet extends ConsumerStatefulWidget {
  const _SaveTemplateSheet({required this.entryId});

  final String entryId;

  @override
  ConsumerState<_SaveTemplateSheet> createState() => _SaveTemplateSheetState();
}

class _SaveTemplateSheetState extends ConsumerState<_SaveTemplateSheet> {
  final TextEditingController _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      return;
    }
    final entry = await ref.read(journalRepositoryProvider).findById(widget.entryId);
    if (entry == null || !mounted) {
      return;
    }
    await ref.read(journalRepositoryProvider).saveTemplate(
      name: name,
      contentDelta: entry.contentDelta,
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.templateSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.pageInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.actionSaveTemplate, style: context.text.card),
          const SizedBox(height: AppSpacing.s3),
          TextField(
            controller: _name,
            autofocus: true,
            decoration: InputDecoration(hintText: context.l10n.templateNameHint),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: AppSpacing.s3),
          FilledButton(
            onPressed: _save,
            child: Text(context.l10n.actionSave),
          ),
        ],
      ),
    );
  }
}

Future<void> showRelationsSheet(BuildContext context, String entryId) {
  return showAppSheet<void>(
    context,
    builder: (_) => _RelationsSheet(entryId: entryId),
  );
}

class _RelationsSheet extends ConsumerWidget {
  const _RelationsSheet({required this.entryId});

  final String entryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final entries = ref.watch(recentEntriesProvider).value ?? const [];
    final selected = ref.watch(relatedIdsProvider(entryId)).value ?? const <String>{};
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.65,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.actionRelations, style: context.text.card),
          const SizedBox(height: AppSpacing.s2),
          Expanded(
            child: ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                if (entry.id == entryId) {
                  return const SizedBox.shrink();
                }
                final checked = selected.contains(entry.id);
                return CheckboxListTile(
                  value: checked,
                  title: Text(entry.hasTitle ? entry.title! : l10n.untitled),
                  subtitle: Text(entry.preview, maxLines: 1, overflow: TextOverflow.ellipsis),
                  onChanged: (value) => ref
                      .read(journalRepositoryProvider)
                      .setEntryRelation(entryId, entry.id, value ?? false),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showPropertiesSheet(BuildContext context, String entryId) {
  return showAppSheet<void>(
    context,
    builder: (_) => _PropertiesSheet(entryId: entryId),
  );
}

class _PropertiesSheet extends ConsumerStatefulWidget {
  const _PropertiesSheet({required this.entryId});

  final String entryId;

  @override
  ConsumerState<_PropertiesSheet> createState() => _PropertiesSheetState();
}

class _PropertiesSheetState extends ConsumerState<_PropertiesSheet> {
  final TextEditingController _key = TextEditingController();
  final TextEditingController _value = TextEditingController();

  @override
  void dispose() {
    _key.dispose();
    _value.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_key.text.trim().isEmpty) {
      return;
    }
    await ref.read(journalRepositoryProvider).setEntryProperty(
      widget.entryId,
      _key.text,
      _value.text,
    );
    if (!mounted) {
      return;
    }
    _key.clear();
    _value.clear();
  }

  @override
  Widget build(BuildContext context) {
    final properties = ref.watch(entryPropertiesProvider(widget.entryId)).value ?? const [];
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.actionProperties, style: context.text.card),
          const SizedBox(height: AppSpacing.s3),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _key,
                  decoration: InputDecoration(hintText: context.l10n.propertyKeyHint),
                ),
              ),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: TextField(
                  controller: _value,
                  decoration: InputDecoration(hintText: context.l10n.propertyValueHint),
                ),
              ),
              IconButton(
                tooltip: context.l10n.actionAdd,
                onPressed: _add,
                icon: Icon(AppIcons.add),
              ),
            ],
          ),
          for (final property in properties)
            ListTile(
              title: Text(property.key),
              subtitle: Text(property.value),
              trailing: IconButton(
                tooltip: context.l10n.actionDelete,
                onPressed: () => ref
                    .read(journalRepositoryProvider)
                    .deleteEntryProperty(widget.entryId, property.key),
                icon: Icon(AppIcons.trash),
              ),
            ),
        ],
      ),
    );
  }
}

Future<EntryTemplate?> pickTemplate(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<EntryTemplate>(
    context: context,
    backgroundColor: context.palette.bgPrimary,
    builder: (sheetContext) => Consumer(
      builder: (context, ref, _) {
        final templates = ref.watch(entryTemplatesProvider).value ?? const [];
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.pageInset),
                child: Text(context.l10n.actionInsertTemplate, style: context.text.card),
              ),
              if (templates.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.pageInset),
                  child: Text(context.l10n.templatesEmpty),
                ),
              for (final template in templates)
                ListTile(
                  title: Text(template.name),
                  onTap: () => Navigator.of(sheetContext).pop(template),
                ),
            ],
          ),
        );
      },
    ),
  );
}
