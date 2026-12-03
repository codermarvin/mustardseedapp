import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/book_group_colors.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../core/widgets/chapter_navigation.dart';
import '../../../../core/widgets/completion_celebration.dart';
import '../../../bible/presentation/screens/trusted_bible_webview_screen.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../../reading_plan/domain/entities/reading_assignment.dart';

class ReadingDetailScreen extends ConsumerStatefulWidget {
  const ReadingDetailScreen({
    super.key,
    required this.assignmentId,
    this.isPrimaryTab = false,
  });

  final String assignmentId;
  final bool isPrimaryTab;

  @override
  ConsumerState<ReadingDetailScreen> createState() =>
      _ReadingDetailScreenState();
}

class _ReadingDetailScreenState extends ConsumerState<ReadingDetailScreen> {
  final TextEditingController _reflectionController = TextEditingController();
  bool _reflectionLoaded = false;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _syncLastOpened();
  }

  @override
  void didUpdateWidget(covariant ReadingDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assignmentId != widget.assignmentId) {
      _reflectionLoaded = false;
      _syncLastOpened();
    }
  }

  void _syncLastOpened() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        final plan = await ref.read(readingPlanProvider.future);
        if (!mounted) return;
        if (plan.assignmentById(widget.assignmentId) != null) {
          await ref
              .read(mustardSeedProvider.notifier)
              .setLastOpenedAssignment(widget.assignmentId);
        }
      } catch (_) {
        // Ignore plan load errors here; build() displays the error state.
      }
    });
  }

  @override
  void dispose() {
    _reflectionController.dispose();
    super.dispose();
  }

  Future<void> _openChapter({
    required String book,
    required int chapter,
    required bool listen,
  }) async {
    final service = ref.read(bibleResourceServiceProvider);
    final preferEmbedded = ref
        .read(mustardSeedProvider)
        .settings
        .preferEmbeddedReader;
    final uri = listen
        ? service.buildListeningUri(book: book, chapter: chapter)
        : service.buildReadingUri(book: book, chapter: chapter);

    if (!listen && preferEmbedded) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TrustedBibleWebViewScreen(
            initialUri: uri,
            title: '$book $chapter',
          ),
        ),
      );
      return;
    }

    final launched = await service.launchTrustedUrl(uri);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open Bible link in external browser.'),
        ),
      );
    }
  }

  Future<void> _markCompleted(ReadingAssignment assignment) async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      final feedback = await ref
          .read(mustardSeedProvider.notifier)
          .completeAssignment(assignment);
      if (!mounted) return;
      if (!feedback.newlyCompleted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Already completed.')));
        return;
      }

      final msg = StringBuffer('Completed ${assignment.displayTitle}!');
      if (feedback.wasRestored) {
        msg.write(' Your plant is restored!');
      }
      if (feedback.stageUpgraded && feedback.newStage != null) {
        msg.write(' Reached ${feedback.newStage!.title}!');
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(msg.toString())));

      final updated = ref.read(mustardSeedProvider);
      await CompletionCelebration.show(
        context,
        assignmentTitle: assignment.displayTitle,
        feedback: feedback,
        currentStage: updated.growthStage,
        stageProgress: updated.stageProgress.progress,
        currentStreak: updated.growthState.currentStreak,
        lifetimeSessions: updated.growthState.lifetimeSessions,
      );
    } finally {
      if (mounted) {
        setState(() => _isCompleting = false);
      }
    }
  }

  void _navigateToAssignment(ReadingAssignment target) {
    if (widget.isPrimaryTab) {
      ref.read(mustardSeedProvider.notifier).setLastOpenedAssignment(target.id);
    } else {
      context.pushReplacement('/reading/${target.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(readingPlanProvider);
    final appState = ref.watch(mustardSeedProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (!_reflectionLoaded) {
      _reflectionController.text =
          appState.reflectionFor(widget.assignmentId)?.content ?? '';
      _reflectionLoaded = true;
    }

    return planAsync.when(
      loading: () => const Scaffold(
        body: LoadingState(label: 'Opening Scripture assignment...'),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Reading')),
        body: EmptyState(
          icon: Icons.menu_book_outlined,
          title: 'Unable to load reading',
          message: 'Error: $err',
        ),
      ),
      data: (plan) {
        final assignment = plan.assignmentById(widget.assignmentId);
        if (assignment == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Reading Not Found')),
            body: const EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Assignment unavailable',
              message: 'This assignment could not be found.',
            ),
          );
        }

        final prev = plan.previousAssignment(assignment.id);
        final next = plan.nextAssignment(assignment.id);
        final isCompleted = appState.isCompleted(assignment.id);
        final isBookmarked = appState.isBookmarked(assignment.id);
        final palette = BookGroupColors.forSectionId(
          assignment.sectionId,
          theme.brightness,
        );
        final baseCardColor =
            theme.cardTheme.color ?? theme.colorScheme.surface;
        final dayProgress = plan.totalAssignments > 0
            ? (assignment.day / plan.totalAssignments).clamp(0.0, 1.0)
            : 0.0;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              'Day ${assignment.day} of ${plan.totalAssignments}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            actions: [
              IconButton(
                tooltip: isBookmarked ? 'Remove Bookmark' : 'Add Bookmark',
                icon: Icon(
                  isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isBookmarked
                      ? (isDark ? AppColors.darkGold : AppColors.mustardGold)
                      : null,
                ),
                onPressed: () {
                  ref
                      .read(mustardSeedProvider.notifier)
                      .toggleBookmark(assignment);
                },
              ),
              IconButton(
                tooltip: 'Toggle Light/Dark Theme',
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
                onPressed: () {
                  final nextMode = isDark ? 'light' : 'dark';
                  ref
                      .read(mustardSeedProvider.notifier)
                      .updateThemeMode(nextMode);
                },
              ),
              if (widget.isPrimaryTab)
                IconButton(
                  tooltip: 'Settings',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: () => context.push('/settings'),
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(3),
              child: LinearProgressIndicator(
                value: dayProgress,
                minHeight: 3,
                color: palette.accent,
                backgroundColor: theme.colorScheme.outline.withValues(
                  alpha: 0.3,
                ),
              ),
            ),
          ),
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: [
              // Scripture-first editorial header card
              Card(
                clipBehavior: Clip.antiAlias,
                color: palette.tintedCardColor(baseCardColor, theme.brightness),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadii.heroCard,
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
                      padding: const EdgeInsets.fromLTRB(22, 22, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: palette.onSurface,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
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
                            children: [
                              Chip(
                                label: Text(
                                  '${assignment.totalChapters} chapter${assignment.totalChapters == 1 ? '' : 's'}',
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              if (assignment.historicalOverview)
                                const Chip(
                                  avatar: Icon(
                                    Icons.diamond_rounded,
                                    size: 15,
                                    color: AppColors.historicalRedDiamond,
                                  ),
                                  label: Text('Historical Overview'),
                                  visualDensity: VisualDensity.compact,
                                ),
                              if (assignment.chronologicalOverview)
                                const Chip(
                                  avatar: Icon(
                                    Icons.circle,
                                    size: 11,
                                    color: AppColors.chronologicalBlueDot,
                                  ),
                                  label: Text('Chronological Overview'),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: FilledButton(
                                  onPressed: () => _openChapter(
                                    book: assignment.primaryBook,
                                    chapter: assignment.primaryStartChapter,
                                    listen: false,
                                  ),
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.menu_book_rounded,
                                        size: 18,
                                      ),
                                      SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'Read on WOL',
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
                                  onPressed: () => _openChapter(
                                    book: assignment.primaryBook,
                                    chapter: assignment.primaryStartChapter,
                                    listen: true,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.headphones_rounded,
                                        size: 18,
                                      ),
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
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Chapter-by-chapter navigation card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chapters in This Assignment',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...assignment.readings.map((reading) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reading.formattedLabel,
                                style: AppTypography.scriptureText(
                                  context,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: reading.chapters.map((ch) {
                                  return ActionChip(
                                    label: Text('Ch $ch'),
                                    onPressed: () => _openChapter(
                                      book: reading.book,
                                      chapter: ch,
                                      listen: false,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        );
                      }),
                      Text(
                        'Scripture text and audio open directly from Watchtower Online Library (wol.jw.org / jw.org) to respect copyright.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Private local reflection journal
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Personal Reflection',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _reflectionController,
                        maxLines: 4,
                        style: AppTypography.scriptureText(
                          context,
                          fontSize: 16,
                          height: 1.5,
                        ),
                        decoration: const InputDecoration(
                          hintText:
                              'Write a private thought or takeaway (stored locally on your device)...',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () async {
                            await ref
                                .read(mustardSeedProvider.notifier)
                                .saveReflection(
                                  assignment.id,
                                  _reflectionController.text,
                                );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Reflection saved locally.'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: const Text('Save Note'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Completion CTA
              FilledButton(
                onPressed: (isCompleted || _isCompleting)
                    ? null
                    : () => _markCompleted(assignment),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.eco_rounded,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        isCompleted
                            ? 'Reading Completed'
                            : (_isCompleting
                                  ? 'Completing...'
                                  : 'Complete Reading & Nourish Seed'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.sm),

              // Restrained Prev / Next Day Navigation
              ChapterNavigation(
                previous: prev,
                next: next,
                onSelect: _navigateToAssignment,
              ),
            ],
          ),
        );
      },
    );
  }
}
