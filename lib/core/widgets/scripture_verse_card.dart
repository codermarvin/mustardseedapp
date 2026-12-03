import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// Quiet editorial Scripture Verse of the Day card using brief public-domain
/// botanical verses (KJV / WEB) rotated deterministically by day of year.
class ScriptureVerseCard extends StatelessWidget {
  const ScriptureVerseCard({super.key, this.referenceDate});

  final DateTime? referenceDate;

  static const List<({String text, String reference})> _verses = [
    (
      text:
          'It is like a grain of mustard seed, which a man took, and cast into his garden; and it grew, and waxed a great tree.',
      reference: 'Luke 13:19 (KJV)',
    ),
    (
      text:
          'And he shall be like a tree planted by the rivers of water, that bringeth forth his fruit in his season.',
      reference: 'Psalm 1:3 (KJV)',
    ),
    (
      text: 'Thy word is a lamp unto my feet, and a light unto my path.',
      reference: 'Psalm 119:105 (KJV)',
    ),
    (
      text:
          'The grass withereth, the flower fadeth: but the word of our God shall stand for ever.',
      reference: 'Isaiah 40:8 (KJV)',
    ),
    (
      text:
          'For he shall be as a tree planted by the waters, and that spreadeth out her roots by the river.',
      reference: 'Jeremiah 17:8 (KJV)',
    ),
    (
      text:
          'So then faith cometh by hearing, and hearing by the word of God.',
      reference: 'Romans 10:17 (KJV)',
    ),
    (
      text:
          'Let us not be weary in well doing: for in due season we shall reap, if we faint not.',
      reference: 'Galatians 6:9 (KJV)',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final date = (referenceDate ?? DateTime.now()).toLocal();
    final dayOfYear = date.difference(DateTime(date.year, 1, 1)).inDays;
    final verse = _verses[dayOfYear % _verses.length];

    return Card(
      color: isDark ? AppColors.darkSurface : AppColors.cardIvory,
      child: Padding(
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.format_quote_rounded,
                  size: 18,
                  color: isDark ? AppColors.darkGold : AppColors.mustardGold,
                ),
                const SizedBox(width: 6),
                Text(
                  'SCRIPTURE REFLECTION',
                  style: AppTypography.sectionOverline(
                    context,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '"${verse.text}"',
              style: AppTypography.scriptureText(
                context,
                fontSize: 16,
                fontStyle: FontStyle.italic,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              verse.reference,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
