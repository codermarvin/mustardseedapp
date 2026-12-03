import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';

/// Displays overall One-Year Bible Reading Schedule progress.
class ReadingProgressCard extends StatelessWidget {
  const ReadingProgressCard({
    super.key,
    required this.completedCount,
    required this.totalAssignments,
    required this.lifetimeSessions,
    this.onTap,
  });

  final int completedCount;
  final int totalAssignments;
  final int lifetimeSessions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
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
                      'One-Year Schedule Progress',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$completedCount / $totalAssignments days',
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
                      '$percentText% complete · $lifetimeSessions lifetime session${lifetimeSessions == 1 ? '' : 's'}',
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
