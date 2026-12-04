import 'package:flutter/material.dart';

import '../../features/reading_plan/domain/entities/reading_assignment.dart';
import '../../features/reading_plan/domain/entities/reading_section.dart';
import '../../l10n/l10n_extensions.dart';
import '../theme/app_theme.dart';
import '../theme/book_group_colors.dart';
import '../theme/design_tokens.dart';
import 'diamond_marker.dart';

/// Expandable Reading Plan section card preserving SBR_E.pdf book-group colors,
/// showing completed, current (up-next), and upcoming assignment states.
class ReadingPlanSection extends StatelessWidget {
  const ReadingPlanSection({
    super.key,
    required this.section,
    required this.filteredAssignments,
    required this.completedIds,
    required this.currentAssignmentId,
    required this.initiallyExpanded,
    required this.filterKey,
    required this.onTapAssignment,
  });

  final ReadingSection section;
  final List<ReadingAssignment> filteredAssignments;
  final Set<String> completedIds;
  final String? currentAssignmentId;
  final bool initiallyExpanded;
  final String filterKey;
  final ValueChanged<ReadingAssignment> onTapAssignment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final palette = BookGroupColors.forSectionId(section.id, theme.brightness);
    final baseCardColor = theme.cardTheme.color ?? theme.colorScheme.surface;

    final sectionDone = section.assignments
        .where((a) => completedIds.contains(a.id))
        .length;
    final sectionProgress = section.assignmentCount == 0
        ? 0.0
        : sectionDone / section.assignmentCount;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Card(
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
              padding: const EdgeInsets.only(left: 5),
              child: ExpansionTile(
                key: ValueKey('${section.id}_$filterKey'),
                initiallyExpanded: initiallyExpanded,
                collapsedBackgroundColor: palette.surface.withValues(
                  alpha: isDark ? 0.85 : 0.72,
                ),
                backgroundColor: palette.surface.withValues(
                  alpha: isDark ? 0.35 : 0.22,
                ),
                collapsedIconColor: palette.onSurface,
                iconColor: palette.accent,
                shape: const Border(),
                collapsedShape: const Border(),
                childrenPadding: const EdgeInsets.only(bottom: AppSpacing.xs),
                title: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        section.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: palette.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.planSectionSubtitle(
                                sectionDone,
                                section.assignmentCount,
                                section.firstDay,
                                section.lastDay,
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.onSurface.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: palette.accent.withValues(
                                alpha: isDark ? 0.22 : 0.14,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: palette.border,
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              l10n.planSectionPercent(
                                (sectionProgress * 100).round(),
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: palette.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: sectionProgress,
                          minHeight: 4,
                          color: palette.accent,
                          backgroundColor: palette.border.withValues(
                            alpha: 0.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                children: filteredAssignments.map((assignment) {
                  final done = completedIds.contains(assignment.id);
                  final isCurrent =
                      !done && assignment.id == currentAssignmentId;

                  return ListTile(
                    dense: true,
                    tileColor: isCurrent
                        ? palette.surface.withValues(
                            alpha: isDark ? 0.45 : 0.40,
                          )
                        : Colors.transparent,
                    leading: CircleAvatar(
                      radius: 15,
                      backgroundColor: done
                          ? palette.accent
                          : (isCurrent
                                ? (isDark
                                      ? AppColors.darkGold
                                      : AppColors.mustardGold)
                                : palette.surface),
                      child: done
                          ? Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: isDark ? AppColors.darkBg : Colors.white,
                            )
                          : Text(
                              '${assignment.day}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isCurrent
                                    ? AppColors.charcoal
                                    : palette.onSurface,
                              ),
                            ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            assignment.displayTitle,
                            style: TextStyle(
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              decoration: done
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkGold
                                  : AppColors.mustardGold,
                              borderRadius: AppRadii.fullPill,
                            ),
                            child: Text(
                              l10n.planUpNextBadge,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.charcoal,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (assignment.historicalOverview)
                          const DiamondMarker(size: 12),
                        if (assignment.chronologicalOverview)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.circle,
                              size: 12,
                              color: AppColors.chronologicalBlueDot,
                            ),
                          ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded, size: 18),
                      ],
                    ),
                    onTap: () => onTapAssignment(assignment),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
