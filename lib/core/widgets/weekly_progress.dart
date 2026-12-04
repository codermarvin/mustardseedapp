import 'package:flutter/material.dart';

import '../../features/garden/domain/growth_engine.dart';
import '../../l10n/l10n_extensions.dart';
import '../database/hive_models.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// Rolling 7-day botanical consistency visualization driven by actual
/// [ReadingHistory] records (never fabricated).
class WeeklyProgress extends StatelessWidget {
  const WeeklyProgress({
    super.key,
    required this.readingHistory,
    this.referenceDate,
    this.title,
  });

  final List<ReadingHistory> readingHistory;
  final DateTime? referenceDate;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = (referenceDate ?? DateTime.now()).toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final weekdayLabels = <String>[
      l10n.weekdayMondayShort,
      l10n.weekdayTuesdayShort,
      l10n.weekdayWednesdayShort,
      l10n.weekdayThursdayShort,
      l10n.weekdayFridayShort,
      l10n.weekdaySaturdayShort,
      l10n.weekdaySundayShort,
    ];

    final activeDates = <String>{
      for (final entry in readingHistory)
        if (entry.sessionIds.isNotEmpty) entry.localDateKey,
    };

    final days = List.generate(7, (index) {
      final date = DateTime(today.year, today.month, today.day - (6 - index));
      final key = MustardSeedGrowthEngine.toLocalDateKey(date);
      return (
        date: date,
        key: key,
        label: weekdayLabels[date.weekday - 1],
        completed: activeDates.contains(key),
        isToday: index == 6,
      );
    });

    final completedDaysCount = days.where((d) => d.completed).length;

    return Card(
      child: Padding(
        padding: AppSpacing.compactCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title ?? l10n.weeklyProgressDefaultTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  l10n.weeklyProgressCount(completedDaysCount),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: days.map((day) {
                final circleBg = day.completed
                    ? theme.colorScheme.primary
                    : (day.isToday
                          ? (isDark
                                ? AppColors.darkGold.withValues(alpha: 0.16)
                                : AppColors.warmMustardSoft)
                          : theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.6));
                final circleBorder = day.completed
                    ? theme.colorScheme.primary
                    : (day.isToday
                          ? (isDark
                                ? AppColors.darkGold
                                : AppColors.mustardGold)
                          : theme.colorScheme.outline);

                return Semantics(
                  label: day.completed
                      ? l10n.weeklyProgressDayCompleted(day.key)
                      : l10n.weeklyProgressDayNone(day.key),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: AppDurations.normal,
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: circleBg,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: circleBorder,
                            width: day.isToday && !day.completed ? 1.6 : 1.0,
                          ),
                        ),
                        child: Center(
                          child: day.completed
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: theme.colorScheme.onPrimary,
                                )
                              : Container(
                                  width: day.isToday ? 6 : 4,
                                  height: day.isToday ? 6 : 4,
                                  decoration: BoxDecoration(
                                    color: day.isToday
                                        ? (isDark
                                              ? AppColors.darkGold
                                              : AppColors.mustardGold)
                                        : theme.colorScheme.onSurfaceVariant
                                              .withValues(alpha: 0.35),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        day.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: day.isToday
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: day.isToday
                              ? theme.colorScheme.onSurface
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
