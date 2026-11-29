import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/icons.dart';
import '../../../../core/design_system/radius.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/di.dart';
import '../../../../core/errors/result.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/dialogs.dart';
import '../../../../shared/widgets/press_feedback.dart';
import '../../../backup/presentation/backup_screen.dart';
import '../../domain/journal_entry.dart';
import 'entry_comments.dart';
import 'entry_extras_sheet.dart';
import 'tag_picker_sheet.dart';

/// Long-press actions, anchored at the finger.
///
/// A bottom sheet would cover the navigation and feel like a page; this is a
/// popover that appears where the entry is, above everything (including the
/// floating navigation), with an icon + label per action.
Future<void> showEntryActions(
  BuildContext context,
  WidgetRef ref,
  JournalEntry entry, {
  Offset? position,
  Future<void> Function()? onInsertTemplate,
  bool reader = false,
}) async {
  final l10n = context.l10n;
  final overlay = Overlay.of(context, rootOverlay: true);
  final size = MediaQuery.sizeOf(context);
  final anchor = position ?? Offset(size.width / 2, size.height / 2);
  final repository = ref.read(journalRepositoryProvider);

  final entryPoint = _clamp(anchor, size, menuWidth: reader ? 232 : 208);
  late OverlayEntry overlayEntry;
  var closed = false;

  void close() {
    if (closed) {
      return;
    }
    closed = true;
    overlayEntry.remove();
  }

  Future<void> run(Future<void> Function() action) async {
    close();
    await action();
  }

  overlayEntry = OverlayEntry(
    builder: (overlayContext) {
      final palette = overlayContext.palette;
      final text = overlayContext.text;
      return Stack(
        children: [
          // Tap anywhere else to dismiss; keeps the list interactive after.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: close,
              onLongPress: close,
            ),
          ),
          PositionedDirectional(
            start: entryPoint.dx,
            top: entryPoint.dy,
            child: _MenuCard(
              entry: entry,
              onCopy: () => run(() async {
                final buffer = StringBuffer();
                if (entry.hasTitle) {
                  buffer.writeln(entry.title);
                }
                buffer.write(entry.plainText);
                await Clipboard.setData(ClipboardData(text: buffer.toString()));
                if (context.mounted) {
                  showAppSnackBar(context, l10n.actionCopied);
                }
              }),
              onPin: () => run(() async {
                final result = await repository.setPinned(
                  entry.id,
                  !entry.isPinned,
                );
                if (context.mounted && result is Err) {
                  showAppSnackBar(context, l10n.errorPersist);
                }
              }),
              onFavorite: () => run(() async {
                final result = await repository.setFavorite(
                  entry.id,
                  !entry.isFavorite,
                );
                if (context.mounted && result is Err) {
                  showAppSnackBar(context, l10n.errorPersist);
                }
              }),
              onTags: () => run(() async {
                await showTagPickerSheet(context, ref, entry.id);
              }),
              onComments: () => run(() => showEntryComments(context, entry.id)),
              onExport: () => run(() async {
                final service = ref.read(backupServiceProvider);
                final file = await service.exportEntryMarkdown(entry);
                if (!context.mounted) {
                  return;
                }
                switch (file) {
                  case Ok(:final value):
                    await service.share(value);
                  case Err():
                    showAppSnackBar(context, l10n.errorPersist);
                }
              }),
              onSaveTemplate: () => run(() async {
                await saveTemplateSheet(context, ref, entry.id);
              }),
              onRelations: () => run(() async {
                await showRelationsSheet(context, entry.id);
              }),
              onProperties: () => run(() async {
                await showPropertiesSheet(context, entry.id);
              }),
              onInsertTemplate: onInsertTemplate == null
                  ? null
                  : () => run(onInsertTemplate),
              reader: reader,
              onDelete: () => run(() async {
                final result = await repository.softDelete(entry.id);
                if (!context.mounted) {
                  return;
                }
                if (result is Ok) {
                  showAppSnackBar(
                    context,
                    l10n.undoDeleted,
                    actionLabel: l10n.undoAction,
                    onAction: () => repository.restore(entry.id),
                  );
                } else {
                  showAppSnackBar(context, l10n.errorPersist);
                }
              }),
              palette: palette,
              text: text,
            ),
          ),
        ],
      );
    },
  );

  overlay.insert(overlayEntry);
  // Safety net: if the route changes, remove the menu.
  WidgetsBinding.instance.addPostFrameCallback((_) {});
}

Offset _clamp(Offset anchor, Size size, {double menuWidth = 208}) {
  const menuHeight = 620.0;
  final dx = math.min(anchor.dx, size.width - menuWidth - 12);
  final dy = math.min(anchor.dy + 8, size.height - menuHeight - 96);
  return Offset(math.max(12, dx), math.max(80, dy));
}

class _MenuCard extends StatefulWidget {
  const _MenuCard({
    required this.entry,
    required this.onCopy,
    required this.onPin,
    required this.onFavorite,
    required this.onTags,
    required this.onComments,
    required this.onExport,
    required this.onSaveTemplate,
    required this.onRelations,
    required this.onProperties,
    required this.onInsertTemplate,
    required this.onDelete,
    required this.reader,
    required this.palette,
    required this.text,
  });

  final JournalEntry entry;
  final VoidCallback onCopy;
  final VoidCallback onPin;
  final VoidCallback onFavorite;
  final VoidCallback onTags;
  final VoidCallback onComments;
  final VoidCallback onExport;
  final VoidCallback onSaveTemplate;
  final VoidCallback onRelations;
  final VoidCallback onProperties;
  final VoidCallback? onInsertTemplate;
  final VoidCallback onDelete;
  final bool reader;
  final AppPalette palette;
  final AppTypography text;

  @override
  State<_MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<_MenuCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final palette = widget.palette;
    final text = widget.text;
    final l10n = context.l10n;
    final rows = widget.reader
        ? <Widget>[
            _MenuRow(
              icon: AppIcons.properties,
              label: l10n.actionProperties,
              onTap: widget.onProperties,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.fileCopy,
              label: l10n.actionSaveTemplate,
              onTap: widget.onSaveTemplate,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.tag,
              label: l10n.actionTags,
              onTap: widget.onTags,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.link,
              label: l10n.actionRelations,
              onTap: widget.onRelations,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.comment,
              label: l10n.actionComments,
              onTap: widget.onComments,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.copy,
              label: l10n.actionCopy,
              onTap: widget.onCopy,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.export,
              label: l10n.settingsExport,
              onTap: widget.onExport,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: _expanded ? AppIcons.close : AppIcons.more,
              label: _expanded ? l10n.actionClose : l10n.editorMore,
              onTap: () => setState(() => _expanded = !_expanded),
              palette: palette,
              text: text,
            ),
            if (_expanded) ...[
              _MenuRow(
                icon: entry.isPinned ? AppIcons.unpin : AppIcons.pin,
                label: entry.isPinned ? l10n.actionUnpin : l10n.actionPin,
                onTap: widget.onPin,
                palette: palette,
                text: text,
              ),
              _MenuRow(
                icon: entry.isFavorite ? AppIcons.starFilled : AppIcons.star,
                label: entry.isFavorite
                    ? l10n.actionUnfavorite
                    : l10n.actionFavorite,
                onTap: widget.onFavorite,
                palette: palette,
                text: text,
              ),
              _MenuRow(
                icon: AppIcons.trash,
                label: l10n.actionMoveToTrash,
                onTap: widget.onDelete,
                destructive: true,
                palette: palette,
                text: text,
              ),
            ],
          ]
        : <Widget>[
            _MenuRow(
              icon: AppIcons.copy,
              label: l10n.actionCopy,
              onTap: widget.onCopy,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: entry.isPinned ? AppIcons.unpin : AppIcons.pin,
              label: entry.isPinned ? l10n.actionUnpin : l10n.actionPin,
              onTap: widget.onPin,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: entry.isFavorite ? AppIcons.starFilled : AppIcons.star,
              label: entry.isFavorite
                  ? l10n.actionUnfavorite
                  : l10n.actionFavorite,
              onTap: widget.onFavorite,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.tag,
              label: l10n.actionTags,
              onTap: widget.onTags,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.comment,
              label: l10n.actionComments,
              onTap: widget.onComments,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.export,
              label: l10n.actionExportEntry,
              onTap: widget.onExport,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.showcase,
              label: l10n.actionSaveTemplate,
              onTap: widget.onSaveTemplate,
              palette: palette,
              text: text,
            ),
            if (widget.onInsertTemplate != null)
              _MenuRow(
                icon: AppIcons.fileText,
                label: l10n.actionInsertTemplate,
                onTap: widget.onInsertTemplate!,
                palette: palette,
                text: text,
              ),
            _MenuRow(
              icon: AppIcons.link,
              label: l10n.actionRelations,
              onTap: widget.onRelations,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.properties,
              label: l10n.actionProperties,
              onTap: widget.onProperties,
              palette: palette,
              text: text,
            ),
            _MenuRow(
              icon: AppIcons.trash,
              label: l10n.actionMoveToTrash,
              onTap: widget.onDelete,
              destructive: true,
              palette: palette,
              text: text,
            ),
          ];

    return Material(
      color: Colors.transparent,
      child: Container(
        width: widget.reader ? 232 : 208,
        decoration: BoxDecoration(
          color: palette.bgSurface,
          borderRadius: AppRadius.all12,
          border: Border.all(color: palette.border, width: 1),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height - 120,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const _MenuDivider(),
                  rows[i],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.s3),
      color: context.palette.border,
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.palette,
    required this.text,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final AppPalette palette;
  final AppTypography text;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return PressFeedback(
      scale: 0.98,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.all12,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s3,
            vertical: 12,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: palette.textSecondary),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  label,
                  style: text.small.copyWith(
                    color: palette.textPrimary,
                    fontWeight: destructive ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
