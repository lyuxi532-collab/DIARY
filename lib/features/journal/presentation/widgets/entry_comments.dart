import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/icons.dart';
import '../../../../core/design_system/radius.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/di.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/dialogs.dart';
import '../../domain/entry_comment.dart';
import '../providers/journal_providers.dart';

Future<void> showEntryComments(BuildContext context, String entryId) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.palette.bgPrimary,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.s3),
          child: EntryCommentsSection(entryId: entryId),
        ),
      ),
    ),
  );
}

/// Self-notes under an entry, in the shape of a comment thread.
///
/// No avatars, no names, no likes — each comment is a timestamp and a line of
/// text, oldest first, with a single quiet input for the next note.
class EntryCommentsSection extends ConsumerWidget {
  const EntryCommentsSection({required this.entryId, super.key});

  final String entryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comments = ref.watch(commentsProvider(entryId));
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s2),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.bgSurface,
          borderRadius: AppRadius.all12,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s3,
            AppSpacing.s3,
            AppSpacing.s3,
            AppSpacing.s2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              comments.when(
                loading: () => const SizedBox(
                  height: 24,
                  child: Center(
                    child: SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 1.2),
                    ),
                  ),
                ),
                error: (error, stack) => Text(
                  context.l10n.errorUnknown,
                  style: context.text.caption.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                data: (items) {
                  if (items.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.s3),
                        _CommentRow(comment: items[i]),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.s2),
              _CommentComposer(entryId: entryId),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment});

  final EntryComment comment;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 56,
          child: Text(
            DateLabels.of(context).time(comment.createdAt.toLocal()),
            style: text.caption.copyWith(color: palette.textMuted),
          ),
        ),
        const SizedBox(width: AppSpacing.s2),
        Expanded(
          child: Text(
            comment.content,
            style: text.small.copyWith(color: palette.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _CommentComposer extends ConsumerStatefulWidget {
  const _CommentComposer({required this.entryId});

  final String entryId;

  @override
  ConsumerState<_CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends ConsumerState<_CommentComposer> {
  final TextEditingController _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final content = _controller.text.trim();
    if (content.isEmpty || _sending) {
      return;
    }
    setState(() => _sending = true);
    final repository = ref.read(journalRepositoryProvider);
    final result = await repository.addComment(
      entryId: widget.entryId,
      content: content,
    );
    if (!mounted) {
      return;
    }
    setState(() => _sending = false);
    if (result is Ok) {
      _controller.clear();
    } else {
      showAppSnackBar(context, context.l10n.errorPersist);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 44,
            child: TextField(
              controller: _controller,
              onSubmitted: (_) => _submit(),
              textInputAction: TextInputAction.send,
              style: text.small.copyWith(color: palette.textPrimary),
              cursorColor: palette.accent,
              decoration: InputDecoration(
                isDense: true,
                hintText: context.l10n.commentsHint,
                hintStyle: text.small.copyWith(color: palette.textFaint),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s3,
                  vertical: AppSpacing.s2,
                ),
                filled: true,
                fillColor: palette.bgPrimary,
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppRadius.all4,
                  borderSide: BorderSide(color: palette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: AppRadius.all4,
                  borderSide: BorderSide(color: palette.textSecondary),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s2),
        SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
            padding: EdgeInsets.zero,
            onPressed: _sending ? null : _submit,
            icon: Icon(AppIcons.send, size: 20, color: palette.textPrimary),
            tooltip: context.l10n.commentsSend,
          ),
        ),
      ],
    );
  }
}
