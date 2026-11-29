import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../../../../core/design_system/radius.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../image_preview_screen.dart';
import '../widgets/attachment_image.dart';

/// Key stored inside the custom block embed. The payload is an attachment UUID,
/// never a machine path (PRD §9.1 / §16.5).
const String journalImageEmbedType = 'journal_image';

/// A hairline rule block (FR-007 分割线).
const String journalDividerEmbedType = 'journal_divider';

/// Renders an image block: tap opens the full-screen viewer, long press hands
/// management (move / delete) back to the editor when one is listening.
class JournalImageEmbedBuilder extends EmbedBuilder {
  const JournalImageEmbedBuilder({this.onManage});

  final void Function(BuildContext context, EmbedContext embed)? onManage;

  @override
  String get key => journalImageEmbedType;

  @override
  bool get expanded => true;

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final value = embedContext.node.value;
    final attachmentId = value is BlockEmbed ? value.data as String : '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s2),
      child: GestureDetector(
        onTap: () => ImagePreviewScreen.open(context, attachmentId),
        onLongPress: onManage == null
            ? null
            : () => onManage!(context, embedContext),
        child: ClipRRect(
          borderRadius: AppRadius.all4,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 420),
            child: JournalAttachmentImage(
              attachmentId: attachmentId,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

class JournalDividerEmbedBuilder extends EmbedBuilder {
  const JournalDividerEmbedBuilder();

  @override
  String get key => journalDividerEmbedType;

  @override
  bool get expanded => true;

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s3),
      child: Container(
        height: AppStroke.hairline,
        color: context.palette.border,
      ),
    );
  }
}

List<EmbedBuilder> journalEmbedBuilders({
  void Function(BuildContext context, EmbedContext embed)? onManage,
}) => <EmbedBuilder>[
  JournalImageEmbedBuilder(onManage: onManage),
  const JournalDividerEmbedBuilder(),
];

/// Builds the block embed inserted at the cursor.
BlockEmbed journalImageEmbed(String attachmentId) {
  return BlockEmbed.custom(
    CustomBlockEmbed(journalImageEmbedType, attachmentId),
  );
}

BlockEmbed journalDividerEmbed() {
  return BlockEmbed.custom(
    CustomBlockEmbed(journalDividerEmbedType, ''),
  );
}