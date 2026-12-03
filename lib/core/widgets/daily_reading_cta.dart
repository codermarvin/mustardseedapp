import 'package:flutter/material.dart';

import '../../features/reading_plan/domain/entities/reading_assignment.dart';
import '../theme/app_theme.dart';
import '../theme/book_group_colors.dart';
import '../theme/design_tokens.dart';

/// Prominent Today's Reading card with SBR_E book-group color coding,
/// primary Continue Reading CTA, Listen action, and Mark Completed control.
class DailyReadingCTA extends StatelessWidget {
  const DailyReadingCTA({
    super.key,
    required this.assignment,
    required this.isCompleted,
    required this.isCompleting,
    required this.onRead,
    required this.onListen,
    required this.onComplete,
  });

  final ReadingAssignment assignment;
  final bool isCompleted;
  final bool isCompleting;
  final VoidCallback onRead;
  final VoidCallback onListen;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BookGroupColors.forSectionId(
      assignment.sectionId,
      theme.brightness,
    );
    final baseCardColor = theme.cardTheme.color ?? theme.colorScheme.surface;

    return Card(
      clipBehavior: Clip.antiAlias,
      color: palette.tintedCardColor(baseCardColor, theme.brightness),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.card,
        side: BorderSide(color: palette.border, width: 1.4),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 5,
            child: ColoredBox(color: palette.accent),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "TODAY'S READING · DAY ${assignment.day}",
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (assignment.historicalOverview)
                      const Tooltip(
                        message: 'Historical overview (Red Diamond)',
                        child: Icon(
                          Icons.diamond_rounded,
                          size: 16,
                          color: AppColors.historicalRedDiamond,
                        ),
                      ),
                    if (assignment.chronologicalOverview)
                      const Padding(
                        padding: EdgeInsets.only(left: 6),
                        child: Tooltip(
                          message: 'Chronological overview (Blue Dot)',
                          child: Icon(
                            Icons.circle,
                            size: 12,
                            color: AppColors.chronologicalBlueDot,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  assignment.displayTitle,
                  style: AppTypography.editorialHeading(
                    context,
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: AppRadii.chip,
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: palette.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              assignment.sectionTitle,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: palette.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${assignment.totalChapters} chapter${assignment.totalChapters == 1 ? '' : 's'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: FilledButton(
                        onPressed: onRead,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.menu_book_rounded, size: 18),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Continue Reading',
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
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: onListen,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.headphones_rounded, size: 18),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Listen',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: (isCompleted || isCompleting)
                        ? null
                        : onComplete,
                    icon: Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 19,
                    ),
                    label: Text(
                      isCompleted
                          ? 'Completed'
                          : (isCompleting
                                ? 'Completing...'
                                : 'Mark Reading Completed'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
