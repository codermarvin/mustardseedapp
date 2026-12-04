import 'package:flutter/material.dart';

import '../../features/reading_plan/domain/entities/reading_assignment.dart';
import '../../l10n/l10n_extensions.dart';
import '../theme/app_theme.dart';
import '../theme/book_group_colors.dart';
import '../theme/design_tokens.dart';
import 'diamond_marker.dart';

/// Prominent Today's Reading card with SBR_E book-group color coding,
/// primary Continue Reading CTA, Listen/Watch action, and Mark Completed control.
class DailyReadingCTA extends StatelessWidget {
  const DailyReadingCTA({
    super.key,
    required this.assignment,
    required this.isCompleted,
    required this.isCompleting,
    required this.onRead,
    this.onListen,
    this.onWatch,
    required this.onComplete,
  });

  final ReadingAssignment assignment;
  final bool isCompleted;
  final bool isCompleting;
  final VoidCallback onRead;
  final VoidCallback? onListen;
  final VoidCallback? onWatch;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
                        l10n.dailyReadingOverline(assignment.day),
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (assignment.historicalOverview)
                      Tooltip(
                        message: l10n.historicalOverviewTooltip,
                        child: const DiamondMarker(size: 14),
                      ),
                    if (assignment.chronologicalOverview)
                      Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: Tooltip(
                          message: l10n.chronologicalOverviewTooltip,
                          child: const Icon(
                            Icons.circle,
                            size: 14,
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
                      l10n.commonChaptersCount(assignment.totalChapters),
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
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.menu_book_rounded, size: 18),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                l10n.continueReadingButton,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (onWatch != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          onPressed: onWatch,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.play_circle_outline_rounded,
                                size: 18,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  l10n.commonWatch,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else if (onListen != null) ...[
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
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.headphones_rounded, size: 18),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  l10n.commonListen,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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
                          ? l10n.commonCompleted
                          : (isCompleting
                                ? l10n.commonCompleting
                                : l10n.markReadingCompletedButton),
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
