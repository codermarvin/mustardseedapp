import 'package:flutter/material.dart';

import '../../l10n/l10n_extensions.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// Compact botanical streak pill badge with accessible semantics.
class StreakIndicator extends StatelessWidget {
  const StreakIndicator({
    super.key,
    required this.streak,
    this.compact = false,
  });

  final int streak;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark
        ? AppColors.darkGold.withValues(alpha: 0.16)
        : AppColors.warmMustardSoft;
    final border = isDark
        ? AppColors.darkGold.withValues(alpha: 0.35)
        : AppColors.mustardGold.withValues(alpha: 0.45);
    final fg = isDark ? AppColors.darkInk : AppColors.charcoal;
    final iconColor = isDark ? AppColors.darkGold : AppColors.deepOlive;
    final label = l10n.commonDaysCount(streak);

    return Semantics(
      label: l10n.streakSemanticLabel(label),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: compact ? 5 : 6,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadii.fullPill,
          border: Border.all(color: border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              streak > 0 ? Icons.local_fire_department_rounded : Icons.eco_rounded,
              size: compact ? 15 : 16,
              color: streak > 0
                  ? (isDark ? AppColors.darkGold : AppColors.mustardGold)
                  : iconColor,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: compact ? 12 : 13,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Editorial AppBar used across primary screens with optional subtitle,
/// streak indicator, and settings navigation button.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.streak,
    this.onSettingsTap,
    this.actions,
    this.useEditorialSerif = false,
  });

  final String title;
  final String? subtitle;
  final int? streak;
  final VoidCallback? onSettingsTap;
  final List<Widget>? actions;
  final bool useEditorialSerif;

  @override
  Size get preferredSize => Size.fromHeight(subtitle != null ? 68 : 58);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      toolbarHeight: preferredSize.height,
      titleSpacing: 20,
      title: LayoutBuilder(
        builder: (context, constraints) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: constraints.hasBoundedWidth
                  ? BoxConstraints(maxWidth: constraints.maxWidth)
                  : const BoxConstraints(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (subtitle != null) ...[
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                  ],
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: useEditorialSerif
                        ? AppTypography.editorialHeading(
                            context,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          )
                        : theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      actions: [
        if (streak != null)
          Padding(
            padding: EdgeInsets.only(right: onSettingsTap != null ? 4 : 16),
            child: StreakIndicator(streak: streak!),
          ),
        ...?actions,
        if (onSettingsTap != null)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: context.l10n.settingsTooltip,
              icon: const Icon(Icons.settings_outlined),
              onPressed: onSettingsTap,
            ),
          ),
      ],
    );
  }
}
