import 'package:flutter/material.dart';

import '../../l10n/l10n_extensions.dart';
import '../theme/design_tokens.dart';

/// Displays reading progress for a goal or overall reading schedule.
class ReadingProgressCard extends StatelessWidget {
  const ReadingProgressCard({
    super.key,
    required this.completedCount,
    required this.totalAssignments,
    required this.lifetimeSessions,
    this.title,
    this.onTap,
  });

  final int completedCount;
  final int totalAssignments;
  final int lifetimeSessions;
  final String? title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final fraction = totalAssignments > 0
        ? (completedCount / totalAssignments).clamp(0.0, 1.0)
        : 0.0;
    final percentText = (fraction * 100).toStringAsFixed(1);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title ?? l10n.readingProgressTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.readingProgressDaysRatio(
                      completedCount,
                      totalAssignments,
                    ),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: AppRadii.fullPill,
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 9,
                  backgroundColor: theme.colorScheme.primary.withValues(
                    alpha: 0.14,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.readingProgressSummary(
                        percentText,
                        lifetimeSessions,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
