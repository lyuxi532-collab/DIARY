import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/design_system/theme.dart';
import '../../domain/journal_entry.dart';
import 'attachment_image.dart';

/// Perforated stamp edges for feed photos (design.md §4.3): a 5px paper
/// margin around each image, bitten through by dots in the page colour so
/// the photo looks pasted on. Feed and share cards only — the Reader keeps
/// clean rectangles, reading is not scrapbooking.
class StampThumbGrid extends ConsumerWidget {
  const StampThumbGrid({required this.entryId, this.max = 9, super.key});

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
        final shown = items.length > max ? max : items.length;
        final remaining = items.length - shown;
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s3),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpacing.s2,
              crossAxisSpacing: AppSpacing.s2,
            ),
            itemCount: shown,
            itemBuilder: (context, index) {
              return StampThumb(
                attachment: items[index],
                overlayCount: index == shown - 1 ? remaining : 0,
              );
            },
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

/// One stamp: image + paper margin + perforation dots + a hair of shadow.
class StampThumb extends StatelessWidget {
  const StampThumb({required this.attachment, this.overlayCount = 0, super.key});

  final AttachmentRef attachment;
  final int overlayCount;

  static const double _margin = 5;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return CustomPaint(
      painter: _PerforationPainter(
        paper: palette.stampPaper,
        hole: palette.bgPrimary,
        shadow: palette.isDark
            ? const Color(0x80000000)
            : const Color(0x2E141414),
      ),
      child: Padding(
        padding: const EdgeInsets.all(_margin),
        child: Stack(
          fit: StackFit.expand,
          children: [
            JournalAttachmentImage(
              attachmentId: attachment.id,
              borderRadius: BorderRadius.zero,
            ),
            if (overlayCount > 0)
              Positioned(
                right: AppSpacing.s1,
                bottom: AppSpacing.s1,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s2,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '+$overlayCount',
                    style: context.text.micro.copyWith(
                      color: palette.onAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Punches the perforation: dots of the page colour along all four edges of
/// the paper margin, so they bite through the stamp into the page beneath
/// (radius 2.4, spacing 9 — design.md §4.3).
class _PerforationPainter extends CustomPainter {
  const _PerforationPainter({
    required this.paper,
    required this.hole,
    required this.shadow,
  });

  final Color paper;
  final Color hole;
  final Color shadow;

  static const double _radius = 2.4;
  static const double _spacing = 9;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect.shift(const Offset(0, 1)),
      Paint()
        ..color = shadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRect(rect, Paint()..color = paper);

    final holePaint = Paint()..color = hole;
    void punchRow(double y) {
      for (var x = _spacing / 2; x < size.width; x += _spacing) {
        canvas.drawCircle(Offset(x, y), _radius, holePaint);
      }
    }

    void punchColumn(double x) {
      for (var y = _spacing / 2; y < size.height; y += _spacing) {
        canvas.drawCircle(Offset(x, y), _radius, holePaint);
      }
    }

    punchRow(0);
    punchRow(size.height);
    punchColumn(0);
    punchColumn(size.width);
  }

  @override
  bool shouldRepaint(_PerforationPainter oldDelegate) =>
      oldDelegate.paper != paper ||
      oldDelegate.hole != hole ||
      oldDelegate.shadow != shadow;
}
