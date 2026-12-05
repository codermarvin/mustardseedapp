import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/theme/goal_colors.dart';
import '../../domain/entities/reading_goal.dart';

/// Displays the active [ReadingGoal]'s color dot and full title without truncation.
class ActiveGoalTitleHeader extends StatelessWidget {
  const ActiveGoalTitleHeader({
    super.key,
    required this.goal,
    this.padding = EdgeInsets.zero,
  });

  final ReadingGoal goal;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final palette = GoalColors.resolve(goal.colorId, brightness);

    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: palette.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              goal.title,
              style: AppTypography.editorialHeading(
                context,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
