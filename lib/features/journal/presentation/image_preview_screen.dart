import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/spacing.dart';
import '../../../core/di.dart';
import '../../../l10n/l10n.dart';
import '../domain/journal_entry.dart';

/// Full-screen photo viewer (FR-009): pinch to zoom, tap the cross to leave.
class ImagePreviewScreen extends ConsumerWidget {
  const ImagePreviewScreen({required this.attachmentId, super.key});

  final String attachmentId;

  static Future<void> open(BuildContext context, String attachmentId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => ImagePreviewScreen(attachmentId: attachmentId),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final repository = ref.watch(journalRepositoryProvider);
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: FutureBuilder<AttachmentRef?>(
        future: repository.findAttachment(attachmentId),
        builder: (context, snapshot) {
          final attachment = snapshot.data;
          if (attachment == null) {
            return Center(
              child: Text(
                l10n.errorNotFound,
                style: const TextStyle(color: Color(0xFFAAAAAA)),
              ),
            );
          }
          return FutureBuilder<File>(
            future: repository.attachmentFile(attachment.relativePath),
            builder: (context, fileSnapshot) {
              final file = fileSnapshot.data;
              return Stack(
                children: [
                  Positioned.fill(
                    child: file == null
                        ? const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: Color(0xFFAAAAAA),
                              ),
                            ),
                          )
                        : InteractiveViewer(
                            maxScale: 6,
                            child: Center(
                              child: Image.file(
                                file,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Center(
                                  child: Text(
                                    l10n.errorNotFound,
                                    style: const TextStyle(
                                      color: Color(0xFFAAAAAA),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                  Positioned(
                    top: MediaQuery.paddingOf(context).top + AppSpacing.s2,
                    right: AppSpacing.s2,
                    child: IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Color(0xFFEEEEEE),
                      ),
                      tooltip: l10n.actionBack,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}