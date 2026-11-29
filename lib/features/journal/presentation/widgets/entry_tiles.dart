import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/icons.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/press_feedback.dart';
import '../../domain/journal_entry.dart';
import '../providers/journal_providers.dart';
import 'attachment_image.dart';
import 'entry_comments.dart';
import 'stamp_thumb.dart';

/// Feed item: time + character count, optional title, excerpt, thumbs, and a
/// self-comment thread that expands in place.
class EntryFeedTile extends ConsumerStatefulWidget {
  const EntryFeedTile({
    required this.entry,
    required this.onTap,
    this.onLongPress,
    super.key,
  });

  final JournalEntry entry;
  final VoidCallback onTap;
  final ValueChanged<Offset>? onLongPress;

  @override
  ConsumerState<EntryFeedTile> createState() => _EntryFeedTileState();
}

class _EntryFeedTileState extends ConsumerState<EntryFeedTile> {
  bool _commentsOpen = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final palette = context.palette;
    final text = context.text;
    final labels = DateLabels.of(context);
    final createdAt = entry.createdAt.toLocal();
    final attachments = ref.watch(entryAttachmentsProvider(entry.id));
    final imageCount = attachments.value?.length ?? 0;
    final commentCount = ref.watch(commentCountProvider(entry.id)).value ?? 0;
    final meta = imageCount > 0
        ? '${context.l10n.charCount(entry.characterCount)} · '
              '${context.l10n.imageCountShort(imageCount)}'
        : context.l10n.charCount(entry.characterCount);

    return Semantics(
      button: true,
      label: entry.hasTitle ? entry.title! : context.l10n.untitled,
      child: PressFeedback(
        scale: 0.995,
        pressedOpacity: 0.85,
        child: GestureDetector(
          onLongPressStart: widget.onLongPress == null
              ? null
              : (details) => widget.onLongPress!(details.globalPosition),
          child: InkWell(
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.s4,
                bottom: AppSpacing.s4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (entry.isPinned) ...[
                        Icon(AppIcons.pin, size: 16, color: palette.textMuted),
                        const SizedBox(width: AppSpacing.s1),
                      ],
                      Text(
                        labels.time(createdAt),
                        style: text.micro.copyWith(color: palette.textMuted),
                      ),
                    ],
                  ),
                  if (entry.hasTitle) ...[
                    const SizedBox(height: AppSpacing.s2),
                    Text(
                      entry.title!,
                      style: text.entryTitle.copyWith(
                        color: palette.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (entry.preview.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s1),
                    Text(
                      entry.preview,
                      style: text.small.copyWith(
                        color: palette.textSecondary,
                        height: 22 / 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (imageCount > 0) StampThumbGrid(entryId: entry.id),
                  const SizedBox(height: AppSpacing.s3),
                  Row(
                    children: [
                      Text(
                        meta,
                        style: text.caption.copyWith(color: palette.textMuted),
                      ),
                      const Spacer(),
                      _CommentToggle(
                        count: commentCount,
                        open: _commentsOpen,
                        onTap: () =>
                            setState(() => _commentsOpen = !_commentsOpen),
                      ),
                    ],
                  ),
                  if (_commentsOpen) EntryCommentsSection(entryId: entry.id),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CommentToggle extends StatelessWidget {
  const _CommentToggle({
    required this.count,
    required this.open,
    required this.onTap,
  });

  final int count;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    return Semantics(
      button: true,
      label: context.l10n.commentsToggle(count),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s1,
              vertical: AppSpacing.s2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  AppIcons.comment,
                  size: 20,
                  color: open ? palette.textPrimary : palette.textMuted,
                ),
                const SizedBox(width: AppSpacing.s1),
                Text(
                  '$count',
                  style: text.caption.copyWith(
                    color: open ? palette.textPrimary : palette.textMuted,
                    fontWeight: open ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact row used by Calendar day lists, Archive and Search results.
class EntryRowTile extends StatelessWidget {
  const EntryRowTile({
    required this.entry,
    required this.onTap,
    this.onLongPress,
    this.showDate = true,
    this.highlightTerms = const <String>[],
    super.key,
  });

  final JournalEntry entry;
  final VoidCallback onTap;
  final ValueChanged<Offset>? onLongPress;
  final bool showDate;
  final List<String> highlightTerms;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final text = context.text;
    final labels = DateLabels.of(context);
    final createdAt = entry.createdAt.toLocal();

    return Semantics(
      button: true,
      label: entry.hasTitle ? entry.title! : context.l10n.untitled,
      child: GestureDetector(
        onLongPressStart: onLongPress == null
            ? null
            : (details) => onLongPress!(details.globalPosition),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showDate)
                  SizedBox(
                    width: 64,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        labels.monthDay(entry.localDate.toDateTime()),
                        style: text.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!showDate)
                        Text(
                          labels.time(createdAt),
                          style: text.caption.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      Text(
                        entry.hasTitle ? entry.title! : context.l10n.untitled,
                        style: text.card.copyWith(
                          color: palette.textPrimary,
                          fontWeight: entry.hasTitle
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (entry.preview.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        HighlightedText(
                          text: entry.preview,
                          terms: highlightTerms,
                          style: text.small.copyWith(
                            color: palette.textSecondary,
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Marks search hits with weight and a surface tint — never colour alone.
class HighlightedText extends StatelessWidget {
  const HighlightedText({
    required this.text,
    required this.terms,
    required this.style,
    this.maxLines = 2,
    super.key,
  });

  final String text;
  final List<String> terms;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (terms.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      );
    }
    final lower = text.toLowerCase();
    final ranges = <(int, int)>[];
    for (final term in terms) {
      if (term.isEmpty) {
        continue;
      }
      var index = lower.indexOf(term);
      while (index >= 0) {
        ranges.add((index, index + term.length));
        index = lower.indexOf(term, index + term.length);
      }
    }
    ranges.sort((a, b) => a.$1.compareTo(b.$1));

    final spans = <TextSpan>[];
    var cursor = 0;
    for (final range in ranges) {
      if (range.$1 < cursor) {
        continue;
      }
      if (range.$1 > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, range.$1)));
      }
      spans.add(
        TextSpan(
          text: text.substring(range.$1, range.$2),
          style: style.copyWith(
            fontWeight: FontWeight.w600,
            backgroundColor: palette.bgSurface,
          ),
        ),
      );
      cursor = range.$2;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
