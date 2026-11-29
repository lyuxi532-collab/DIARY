import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/radius.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../../../core/design_system/icons.dart';
import '../../../../core/di.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/journal_entry.dart';

/// Attachment metadata for one entry (thumbnails in lists, embed lookup).
final entryAttachmentsProvider =
    FutureProvider.family<List<AttachmentRef>, String>((ref, entryId) {
      return ref.watch(journalRepositoryProvider).attachmentsFor(entryId);
    });

final attachmentRefProvider = FutureProvider.family<AttachmentRef?, String>((
  ref,
  attachmentId,
) {
  return ref.watch(journalRepositoryProvider).findAttachment(attachmentId);
});

final attachmentFileProvider = FutureProvider.family<File?, String>((
  ref,
  relativePath,
) async {
  final repo = ref.watch(journalRepositoryProvider);
  final file = await repo.attachmentFile(relativePath);
  return await file.exists() ? file : null;
});

/// Resolves an `attachmentId` to bytes through the repository, never through an
/// absolute path stored in the document (PRD §9.1).
class JournalAttachmentImage extends ConsumerWidget {
  const JournalAttachmentImage({
    required this.attachmentId,
    this.fit = BoxFit.cover,
    this.borderRadius = AppRadius.all4,
    super.key,
  });

  final String attachmentId;
  final BoxFit fit;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ref0 = ref.watch(attachmentRefProvider(attachmentId));
    return ref0.when(
      loading: () => _Placeholder(
        borderRadius: borderRadius,
        child: const SizedBox.shrink(),
      ),
      error: (_, _) => _MissingImage(borderRadius: borderRadius),
      data: (attachment) {
        if (attachment == null) {
          return _MissingImage(borderRadius: borderRadius);
        }
        final file = ref.watch(attachmentFileProvider(attachment.relativePath));
        return file.when(
          loading: () => _Placeholder(
            borderRadius: borderRadius,
            child: const SizedBox.shrink(),
          ),
          error: (_, _) => _MissingImage(borderRadius: borderRadius),
          data: (file) {
            if (file == null) {
              return _MissingImage(borderRadius: borderRadius);
            }
            return ClipRRect(
              borderRadius: borderRadius,
              child: Image.file(
                file,
                fit: fit,
                filterQuality: FilterQuality.medium,
                errorBuilder: (context, error, stack) =>
                    _MissingImage(borderRadius: borderRadius),
              ),
            );
          },
        );
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.child, required this.borderRadius});

  final Widget child;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.bgSurface,
        borderRadius: borderRadius,
      ),
      child: child,
    );
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage({required this.borderRadius});

  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.bgSurface,
        borderRadius: borderRadius,
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.imageMissing, size: 16, color: palette.textSecondary),
            const SizedBox(height: 4),
            Text(
              context.l10n.readerMissingImage,
              style: context.text.caption.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Moments-style image grid: 1 image = wide banner, 2 = two columns, ≥3 = a
/// 3-column grid capped at 9 with a "+N" overlay on the last cell.
/// Kept for share/export cards; the feed uses stamp edges instead.
class AttachmentThumbs extends ConsumerWidget {
  const AttachmentThumbs({required this.entryId, this.max = 9, super.key});

  final String entryId;
  final int max;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attachments = ref.watch(entryAttachmentsProvider(entryId));
    return attachments.maybeWhen(
      data: (items) {
        if (items.isEmpty) {
          return const SizedBox.shrink();
        }
        final total = items.length;
        final shown = total > max ? max : total;
        final remaining = total - shown;

        if (shown == 1) {
          return Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s3),
            child: ClipRRect(
              borderRadius: AppRadius.all12,
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: JournalAttachmentImage(attachmentId: items.first.id),
              ),
            ),
          );
        }

        final columns = shown == 2 ? 2 : 3;
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s3),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
            ),
            itemCount: shown,
            itemBuilder: (context, index) {
              final isLast = index == shown - 1;
              final attachment = items[index];
              return ClipRRect(
                borderRadius: AppRadius.all4,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    JournalAttachmentImage(
                      attachmentId: attachment.id,
                      borderRadius: AppRadius.all4,
                    ),
                    if (isLast && remaining > 0)
                      Positioned(
                        right: AppSpacing.s2,
                        bottom: AppSpacing.s2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.s2,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: context.palette.accent,
                            borderRadius: AppRadius.all8,
                          ),
                          child: Text(
                            '+$remaining',
                            style: context.text.micro.copyWith(
                              color: context.palette.onAccent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
