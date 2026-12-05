import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/book_group_colors.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../core/widgets/chapter_navigation.dart';
import '../../../../core/widgets/completion_celebration.dart';
import '../../../../core/widgets/diamond_marker.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../bible/data/bible_audio_availability_service.dart';
import '../../../bible/presentation/screens/trusted_bible_webview_screen.dart';
import '../../../goals/domain/goal_plan_resolver.dart';
import '../../../goals/presentation/widgets/active_goal_title_header.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../../reading_plan/domain/entities/reading_assignment.dart';
import '../widgets/reflection_editor_card.dart';

enum _ChapterOpenMode { read, listen, watch }

class ReadingDetailScreen extends ConsumerStatefulWidget {
  const ReadingDetailScreen({
    super.key,
    required this.assignmentId,
    this.goalId,
    this.isPrimaryTab = false,
  });

  final String assignmentId;
  final String? goalId;
  final bool isPrimaryTab;

  @override
  ConsumerState<ReadingDetailScreen> createState() =>
      _ReadingDetailScreenState();
}

class _ReadingDetailScreenState extends ConsumerState<ReadingDetailScreen> {
  bool _isCompleting = false;

  String get _resolvedGoalId =>
      widget.goalId ?? ref.read(mustardSeedProvider).activeGoal.id;

  @override
  void initState() {
    super.initState();
    _syncLastOpened();
  }

  @override
  void didUpdateWidget(covariant ReadingDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assignmentId != widget.assignmentId ||
        oldWidget.goalId != widget.goalId) {
      _isCompleting = false;
      _syncLastOpened();
    }
  }

  void _syncLastOpened() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        final goalId = _resolvedGoalId;
        final basePlan = await ref.read(readingPlanProvider.future);
        if (!mounted) return;
        final appState = ref.read(mustardSeedProvider);
        final goal = appState.goalById(goalId) ?? appState.activeGoal;
        final plan = GoalPlanResolver.resolve(goal: goal, basePlan: basePlan);
        final assignment = plan.assignmentById(widget.assignmentId);
        if (assignment != null &&
            !appState.isAssignmentCompleted(assignment)) {
          await ref
              .read(mustardSeedProvider.notifier)
              .setLastOpenedAssignment(widget.assignmentId, goalId: goalId);
        }
      } catch (_) {
        // Ignore plan load errors here; build() displays the error state.
      }
    });
  }

  Future<void> _openChapter({
    required ReadingAssignment assignment,
    required String book,
    required int chapter,
    required _ChapterOpenMode mode,
    required String source,
  }) async {
    final service = ref.read(bibleResourceServiceProvider);
    final settings = ref.read(mustardSeedProvider).settings;
    final preferEmbedded = settings.preferEmbeddedReader;
    final bibleLanguage = settings.bibleLanguage;
    final bibleVersion = settings.bibleVersion;
    final analytics = ref.read(analyticsServiceProvider);
    unawaited(
      analytics.logEvent(
        AnalyticsEventNames.bibleChapterOpened,
        parameters: {
          'assignment_id': assignment.id,
          'book': book,
          'chapter': chapter,
          'mode': mode.name,
          'bible_version': bibleVersion.id,
          'reader_type': preferEmbedded
              ? 'embedded_webview'
              : 'external_browser',
          'source': source,
        },
      ),
    );
    final uri = switch (mode) {
      _ChapterOpenMode.read => service.buildReadingUri(
        book: book,
        chapter: chapter,
        language: bibleLanguage,
        version: bibleVersion,
      ),
      _ChapterOpenMode.listen => service.buildListeningUri(
        book: book,
        chapter: chapter,
        language: bibleLanguage,
      ),
      _ChapterOpenMode.watch => service.buildWatchingUri(
        book: book,
        chapter: chapter,
        language: bibleLanguage,
      ),
    };

    if (preferEmbedded) {
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: 'bible_webview'),
          builder: (_) => TrustedBibleWebViewScreen(
            initialUri: uri,
            title: '$book $chapter',
            assignment: assignment,
            book: book,
            chapter: chapter,
          ),
        ),
      );
      return;
    }

    final launched = await service.launchTrustedUrl(uri);
    if (!launched) {
      unawaited(
        analytics.logEvent(
          AnalyticsEventNames.bibleLinkLaunchFailed,
          parameters: {'mode': mode.name, 'source': source},
        ),
      );
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.readingDetailExternalLinkError)),
      );
    }
  }

  Future<void> _markCompleted(ReadingAssignment assignment) async {
    if (_isCompleting) return;
    final completingAssignmentId = assignment.id;
    setState(() => _isCompleting = true);
    try {
      final goalId = _resolvedGoalId;
      final feedback = await ref
          .read(mustardSeedProvider.notifier)
          .completeAssignment(assignment, goalId: goalId);
      if (!mounted) return;
      final l10n = context.l10n;
      if (!feedback.newlyCompleted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.readingDetailAlreadyCompleted)),
        );
        return;
      }

      final msg = StringBuffer(
        l10n.readingDetailCompletedPrefix(assignment.displayTitle),
      );
      if (feedback.wasRestored) {
        msg.write(' ${l10n.readingDetailRestoredSuffix}');
      }
      if (feedback.stageUpgraded && feedback.newStage != null) {
        msg.write(
          ' ${l10n.readingDetailReachedStageSuffix(feedback.newStage!.localizedTitle(l10n))}',
        );
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(msg.toString())));

      final updated = ref.read(mustardSeedProvider);
      final updatedPlan =
          ref.read(resolvedPlanForGoalProvider(goalId)).valueOrNull;
      final totalSessions = updatedPlan?.totalAssignments;
      final updatedGrowth = updated.growthStateForGoal(goalId);
      final updatedStage = updated.growthStageForGoal(
        goalId,
        totalGoalSessions: totalSessions,
      );
      final updatedProgress = updated.stageProgressForGoal(
        goalId,
        totalGoalSessions: totalSessions,
      );
      await CompletionCelebration.show(
        context,
        assignmentTitle: assignment.displayTitle,
        feedback: feedback,
        currentStage: updatedStage,
        stageProgress: updatedProgress.progress,
        currentStreak: updatedGrowth.currentStreak,
        lifetimeSessions: updatedGrowth.lifetimeSessions,
      );
      if (!mounted) return;
      await ref
          .read(mustardSeedProvider.notifier)
          .maybeRequestInAppReview(feedback: feedback);
    } catch (error, stackTrace) {
      _logError('Failed to complete reading assignment', error, stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.readingCompleteError)),
      );
    } finally {
      if (mounted && widget.assignmentId == completingAssignmentId) {
        setState(() => _isCompleting = false);
      }
    }
  }

  static void _logError(String message, Object error, StackTrace stackTrace) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': 'error',
        'message': message,
        'errorType': error.runtimeType.toString(),
        'errorMessage': error.toString(),
      }),
      name: 'ReadingDetailScreen',
      error: error,
      stackTrace: stackTrace,
    );
  }

  void _navigateToAssignment(
    ReadingAssignment target, {
    required ReadingAssignment current,
  }) {
    final source = target.day < current.day
        ? ReadingEntrySource.prevNav
        : ReadingEntrySource.nextNav;
    final goalId = _resolvedGoalId;
    final isCompleted = ref
        .read(mustardSeedProvider)
        .isAssignmentCompleted(target);
    unawaited(
      ref.read(analyticsServiceProvider).logEvent(
        AnalyticsEventNames.assignmentOpened,
        parameters: {
          'assignment_id': target.id,
          'day': target.day,
          'section_id': target.sectionId,
          'source': source.value,
          'is_completed': isCompleted,
        },
      ),
    );
    if (widget.isPrimaryTab) {
      if (isCompleted) {
        context.push('/reading/$goalId/${target.id}');
      } else {
        ref
            .read(mustardSeedProvider.notifier)
            .setLastOpenedAssignment(target.id, goalId: goalId);
      }
    } else {
      context.pushReplacement('/reading/$goalId/${target.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final appState = ref.watch(mustardSeedProvider);
    final goalId = widget.goalId ?? appState.activeGoal.id;
    final planAsync = ref.watch(resolvedPlanForGoalProvider(goalId));
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return planAsync.when(
      loading: () => Scaffold(
        body: LoadingState(label: l10n.readingDetailLoadingLabel),
      ),
      error: (err, stackTrace) {
        _logError('Failed to load reading schedule', err, stackTrace);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.readingDetailAppBarFallback)),
          body: EmptyState(
            icon: Icons.menu_book_outlined,
            title: l10n.readTabLoadErrorTitle,
            message: l10n.planLoadErrorMessage,
            actionLabel: l10n.commonRetry,
            onAction: () => ref.invalidate(readingPlanProvider),
          ),
        );
      },
      data: (plan) {
        final assignment = plan.assignmentById(widget.assignmentId);
        if (assignment == null) {
          return Scaffold(
            appBar: AppBar(title: Text(l10n.readingDetailNotFoundTitle)),
            body: EmptyState(
              icon: Icons.search_off_rounded,
              title: l10n.readingDetailUnavailableTitle,
              message: l10n.readingDetailUnavailableMessage,
            ),
          );
        }

        final prev = plan.previousAssignment(assignment.id);
        final next = plan.nextAssignment(assignment.id);
        final isCompleted = appState.isAssignmentCompleted(assignment);
        final isBookmarked = appState.isBookmarked(assignment.id);
        final readChapterCount = appState.readChapterCountFor(assignment);
        final allChaptersRead =
            assignment.totalChapters > 0 &&
            readChapterCount >= assignment.totalChapters;
        final palette = BookGroupColors.forSectionId(
          assignment.sectionId,
          theme.brightness,
        );
        final baseCardColor =
            theme.cardTheme.color ?? theme.colorScheme.surface;
        final dayProgress = plan.totalAssignments > 0
            ? (assignment.day / plan.totalAssignments).clamp(0.0, 1.0)
            : 0.0;
        final bibleVersion = appState.settings.bibleVersion;
        final bibleLanguage = appState.settings.bibleLanguage;
        final isSignLanguage = bibleLanguage.isSignLanguage;
        final hasAudio = isSignLanguage || !bibleVersion.supportsAudio
            ? false
            : (ref
                      .watch(
                        bibleAudioAvailabilityProvider(
                          BibleAudioQuery(
                            book: assignment.primaryBook,
                            chapter: assignment.primaryStartChapter,
                            language: bibleLanguage,
                          ),
                        ),
                      )
                      .valueOrNull ??
                  bibleLanguage.isEnglish);

        return Scaffold(
          appBar: AppBar(
            title: Text(
              l10n.readingDetailDayOfTotal(
                assignment.day,
                plan.totalAssignments,
              ),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            actions: [
              IconButton(
                tooltip: isBookmarked
                    ? l10n.readingDetailRemoveBookmark
                    : l10n.readingDetailAddBookmark,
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
                tooltip: l10n.readingDetailToggleTheme,
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
                onPressed: () {
                  final nextMode = isDark ? 'light' : 'dark';
                  ref
                      .read(mustardSeedProvider.notifier)
                      .updateThemeMode(
                        nextMode,
                        source: 'reading_detail_toggle',
                      );
                },
              ),
              if (widget.isPrimaryTab)
                IconButton(
                  tooltip: l10n.settingsTooltip,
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
              if (widget.isPrimaryTab) ...[
                ActiveGoalTitleHeader(
                  goal: appState.goalById(goalId) ?? appState.activeGoal,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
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
                      padding: const EdgeInsets.fromLTRB(21, 20, 16, 16),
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
                                  l10n.commonChaptersCount(
                                    assignment.totalChapters,
                                  ),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              if (assignment.historicalOverview)
                                Chip(
                                  avatar: const DiamondMarker(size: 13),
                                  label: Text(l10n.historicalOverviewLabel),
                                  visualDensity: VisualDensity.compact,
                                ),
                              if (assignment.chronologicalOverview)
                                Chip(
                                  avatar: const Icon(
                                    Icons.circle,
                                    size: 13,
                                    color: AppColors.chronologicalBlueDot,
                                  ),
                                  label: Text(l10n.chronologicalOverviewLabel),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton(
                                  onPressed: () => _openChapter(
                                    assignment: assignment,
                                    book: assignment.primaryBook,
                                    chapter: assignment.primaryStartChapter,
                                    mode: _ChapterOpenMode.read,
                                    source: 'detail_primary',
                                  ),
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.menu_book_rounded,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          l10n.commonRead,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (isSignLanguage) ...[
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _openChapter(
                                      assignment: assignment,
                                      book: assignment.primaryBook,
                                      chapter: assignment.primaryStartChapter,
                                      mode: _ChapterOpenMode.watch,
                                      source: 'detail_primary',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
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
                              ] else if (hasAudio) ...[
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _openChapter(
                                      assignment: assignment,
                                      book: assignment.primaryBook,
                                      chapter: assignment.primaryStartChapter,
                                      mode: _ChapterOpenMode.listen,
                                      source: 'detail_primary',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.headphones_rounded,
                                          size: 18,
                                        ),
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.readingDetailChaptersHeader,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: allChaptersRead
                                  ? theme.colorScheme.primaryContainer
                                  : theme.colorScheme.surfaceContainerHighest
                                        .withValues(alpha: 0.7),
                              borderRadius: AppRadii.fullPill,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (allChaptersRead) ...[
                                  Icon(
                                    Icons.check_rounded,
                                    size: 13,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  l10n.readingDetailChaptersReadCount(
                                    readChapterCount,
                                    assignment.totalChapters,
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: allChaptersRead
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
                                  final isChapterRead = appState.isChapterRead(
                                    assignment.id,
                                    reading.book,
                                    ch,
                                  );
                                  return _ChapterReadChip(
                                    book: reading.book,
                                    chapter: ch,
                                    isRead: isChapterRead,
                                    isAssignmentCompleted: isCompleted,
                                    onToggleRead: () {
                                      ref
                                          .read(mustardSeedProvider.notifier)
                                          .toggleChapterRead(
                                            assignment,
                                            book: reading.book,
                                            chapter: ch,
                                          );
                                    },
                                    onOpenChapter: () => _openChapter(
                                      assignment: assignment,
                                      book: reading.book,
                                      chapter: ch,
                                      mode: isSignLanguage
                                          ? _ChapterOpenMode.watch
                                          : _ChapterOpenMode.read,
                                      source: 'chapter_chip',
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        );
                      }),
                      Text(
                        l10n.readingDetailCopyrightNotice,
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
              ReflectionEditorCard(
                key: ValueKey('reflection_${assignment.id}'),
                assignmentId: assignment.id,
                initialContent:
                    appState.reflectionFor(assignment.id)?.content ?? '',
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
                            ? l10n.readingDetailReadingCompleted
                            : (_isCompleting
                                  ? l10n.commonCompleting
                                  : l10n.readingDetailCompleteAndNourish),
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
                onSelect: (target) =>
                    _navigateToAssignment(target, current: assignment),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ChapterReadChip extends StatelessWidget {
  const _ChapterReadChip({
    required this.book,
    required this.chapter,
    required this.isRead,
    required this.isAssignmentCompleted,
    required this.onToggleRead,
    required this.onOpenChapter,
  });

  final String book;
  final int chapter;
  final bool isRead;
  final bool isAssignmentCompleted;
  final VoidCallback onToggleRead;
  final VoidCallback onOpenChapter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final backgroundColor = isRead
        ? theme.colorScheme.primaryContainer.withValues(
            alpha: isDark ? 0.65 : 0.78,
          )
        : (theme.chipTheme.backgroundColor ?? theme.colorScheme.surface);
    final borderColor = isRead
        ? theme.colorScheme.primary.withValues(alpha: isDark ? 0.55 : 0.4)
        : (theme.chipTheme.side?.color ?? theme.colorScheme.outline);
    final labelColor = isRead
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurface;
    final toggleTooltip = isAssignmentCompleted
        ? l10n.chapterChipReadTooltip(book, chapter)
        : (isRead
              ? l10n.chapterChipMarkUnreadTooltip(book, chapter)
              : l10n.chapterChipMarkReadTooltip(book, chapter));

    return Material(
      color: backgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.chip,
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: toggleTooltip,
            child: Semantics(
              button: true,
              checked: isRead,
              label: toggleTooltip,
              child: InkWell(
                onTap: isAssignmentCompleted ? null : onToggleRead,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
                  child: Icon(
                    isRead
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 18,
                    color: isRead
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          Container(width: 1, height: 18, color: borderColor),
          Tooltip(
            message: l10n.chapterChipOpenWolTooltip(book, chapter),
            child: InkWell(
              onTap: onOpenChapter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 12, 9),
                child: Text(
                  l10n.chapterChipLabel(chapter),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: labelColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
