import 'package:flutter/material.dart';

import '../../l10n/l10n_extensions.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';

/// A daily Scripture reflection entry from the New World Translation (wol.jw.org).
class ScriptureVerse {
  const ScriptureVerse({
    required this.text,
    required this.reference,
    required this.book,
    required this.chapter,
  });

  final String text;
  final String reference;
  final String book;
  final int chapter;
}

/// Quiet editorial Scripture Verse of the Day card using New World Translation
/// verses from wol.jw.org rotated deterministically by day of year.
class ScriptureVerseCard extends StatelessWidget {
  const ScriptureVerseCard({
    super.key,
    this.referenceDate,
    this.onOpenVerse,
  });

  final DateTime? referenceDate;
  final ValueChanged<ScriptureVerse>? onOpenVerse;

  static const List<ScriptureVerse> _verses = [
    ScriptureVerse(
      text:
          'It is like a mustard grain that a man took and planted in his garden, and it grew and became a tree, and the birds of heaven nested in its branches.',
      reference: 'Luke 13:19 (NWT)',
      book: 'Luke',
      chapter: 13,
    ),
    ScriptureVerse(
      text:
          'He will be like a tree planted by streams of water, a tree that produces fruit in its season, the foliage of which does not wither. And everything he does will succeed.',
      reference: 'Psalm 1:3 (NWT)',
      book: 'Psalms',
      chapter: 1,
    ),
    ScriptureVerse(
      text: 'Your word is a lamp to my foot, and a light for my path.',
      reference: 'Psalm 119:105 (NWT)',
      book: 'Psalms',
      chapter: 119,
    ),
    ScriptureVerse(
      text:
          'The green grass dries up, the blossom withers, but the word of our God endures forever.',
      reference: 'Isaiah 40:8 (NWT)',
      book: 'Isaiah',
      chapter: 40,
    ),
    ScriptureVerse(
      text:
          'He will become like a tree planted by the waters, that sends out its roots to the stream.',
      reference: 'Jeremiah 17:8 (NWT)',
      book: 'Jeremiah',
      chapter: 17,
    ),
    ScriptureVerse(
      text:
          'So faith follows the thing heard. In turn, what is heard is through the word about Christ.',
      reference: 'Romans 10:17 (NWT)',
      book: 'Romans',
      chapter: 10,
    ),
    ScriptureVerse(
      text:
          'So let us not give up in doing what is fine, for in due time we will reap if we do not tire out.',
      reference: 'Galatians 6:9 (NWT)',
      book: 'Galatians',
      chapter: 6,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final date = (referenceDate ?? DateTime.now()).toLocal();
    final dayOfYear = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(date.year, 1, 1)).inDays;
    final verse = _verses[dayOfYear % _verses.length];

    return Card(
      clipBehavior: Clip.antiAlias,
      color: isDark ? AppColors.darkSurface : AppColors.cardIvory,
      child: InkWell(
        onTap: onOpenVerse == null ? null : () => onOpenVerse!(verse),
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
                    l10n.scriptureReflectionOverline,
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      verse.reference,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (onOpenVerse != null) ...[
                    Text(
                      l10n.scriptureSourceDomain,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.open_in_new_rounded,
                      size: 14,
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
