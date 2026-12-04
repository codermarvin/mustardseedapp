import 'package:flutter/material.dart';

import '../../features/reading_plan/domain/entities/reading_assignment.dart';
import '../../l10n/l10n_extensions.dart';

/// Restrained previous/next assignment navigation bar for the Bible Reader.
class ChapterNavigation extends StatelessWidget {
  const ChapterNavigation({
    super.key,
    required this.previous,
    required this.next,
    required this.onSelect,
  });

  final ReadingAssignment? previous;
  final ReadingAssignment? next;
  final ValueChanged<ReadingAssignment> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: previous == null ? null : () => onSelect(previous!),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.arrow_back_rounded, size: 18),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    previous == null
                        ? l10n.chapterNavStart
                        : l10n.commonDayNumber(previous!.day),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton(
            onPressed: next == null ? null : () => onSelect(next!),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    next == null
                        ? l10n.chapterNavEnd
                        : l10n.commonDayNumber(next!.day),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
