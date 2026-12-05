import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/theme/goal_colors.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../core/widgets/completion_celebration.dart';
import '../../../../core/widgets/daily_reading_cta.dart';
import '../../../../core/widgets/garden_growth_card.dart';
import '../../../../core/widgets/reading_progress_card.dart';
import '../../../../core/widgets/scripture_verse_card.dart';
import '../../../../core/widgets/weekly_progress.dart';
import '../../../bible/data/bible_audio_availability_service.dart';
import '../../../bible/presentation/screens/trusted_bible_webview_screen.dart';
import '../../../goals/presentation/widgets/active_goal_title_header.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../../reading_plan/domain/entities/reading_assignment.dart';
import '../../../../l10n/l10n_extensions.dart';

class HomeGardenScreen extends ConsumerStatefulWidget {
  const HomeGardenScreen({super.key});

  @override
  ConsumerState<HomeGardenScreen> createState() => _HomeGardenScreenState();
}

class _HomeGardenScreenState extends ConsumerState<HomeGardenScreen>
    with WidgetsBindingObserver {
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref
          .read(mustardSeedProvider.notifier)
          .evaluateCurrentDate(isAppResume: true);
    }
  }

  String _timeGreeting(AppLocalizations l10n, String displayName) {
    final hour = DateTime.now().hour;
    final base = hour < 12
        ? l10n.greetingMorning
        : (hour < 17 ? l10n.greetingAfternoon : l10n.greetingEvening);
    final trimmed = displayName.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'reader') {
      return base;
    }
    return l10n.greetingWithName(base, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final appState = ref.watch(mustardSeedProvider);
    final activeGoal = appState.activeGoal;
    final activeGoals = appState.activeGoals;
    final planAsync = ref.watch(activeGoalPlanProvider);
    final theme = Theme.of(context);
    final activeGrowth = appState.growthStateForGoal(activeGoal.id);
    final activePalette = GoalColors.resolve(
      activeGoal.colorId,
      theme.brightness,
    );

    return Scaffold(
      appBar: AppHeader(
        subtitle: _timeGreeting(l10n, appState.profile.displayName),
        title: l10n.appName,
        useEditorialSerif: true,
        streak: activeGrowth.currentStreak,
        onSettingsTap: () => context.push('/settings'),
      ),
      body: planAsync.when(
        loading: () => LoadingState(label: l10n.homeLoadingLabel),
        error: (err, stackTrace) {
          _logError('Failed to load reading schedule', err, stackTrace);
          return EmptyState(
            icon: Icons.eco_outlined,
            title: l10n.homeLoadErrorTitle,
            message: l10n.planLoadErrorMessage,
            actionLabel: l10n.commonRetry,
            onAction: () => ref.invalidate(readingPlanProvider),
          );
        },
        data: (plan) {
          final completedIdsForGoal = appState.completedAssignmentIdsForPlan(
            plan,
          );
          final todayAssignment = plan.nextIncompleteAssignment(
            completedIdsForGoal,
          );
          final totalAssignments = plan.totalAssignments;
          final completedCount = completedIdsForGoal.length;

          final lastOpenedId = appState.settings.lastOpenedAssignmentForGoal(
            activeGoal.id,
          );
          final resumeAssignment =
              (lastOpenedId != null &&
                  todayAssignment != null &&
                  lastOpenedId != todayAssignment.id &&
                  !completedIdsForGoal.contains(lastOpenedId))
              ? plan.assignmentById(lastOpenedId)
              : null;

          final proportionalSessions = activeGoal.isDefault
              ? null
              : totalAssignments;
          final activeStage = appState.growthStageForGoal(
            activeGoal.id,
            totalGoalSessions: proportionalSessions,
          );
          final activeCondition = appState.plantConditionForGoal(activeGoal.id);
          final activeStageProgress = appState.stageProgressForGoal(
            activeGoal.id,
            totalGoalSessions: proportionalSessions,
          );

          final bibleVersion = appState.settings.bibleVersion;
          final bibleLanguage = appState.settings.bibleLanguage;
          final isSignLanguage = bibleLanguage.isSignLanguage;
          final hasTodayAudio =
              todayAssignment == null ||
                  isSignLanguage ||
                  !bibleVersion.supportsAudio
              ? false
              : (ref
                        .watch(
                          bibleAudioAvailabilityProvider(
                            BibleAudioQuery(
                              book: todayAssignment.primaryBook,
                              chapter: todayAssignment.primaryStartChapter,
                              language: bibleLanguage,
                            ),
                          ),
                        )
                        .valueOrNull ??
                    bibleLanguage.isEnglish);

          return RefreshIndicator(
            onRefresh: () async {
              ref.read(mustardSeedProvider.notifier).evaluateCurrentDate();
              try {
                final _ = await ref.refresh(readingPlanProvider.future);
              } catch (error, stackTrace) {
                _logError(
                  'Failed to refresh reading schedule',
                  error,
                  stackTrace,
                );
              }
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              children: [
                ActiveGoalTitleHeader(goal: activeGoal),

                const SizedBox(height: AppSpacing.sm),

                // Visual centerpiece: The evolving Mustard Plant for the active goal
                GardenGrowthCard(
                  stage: activeStage,
                  condition: activeCondition,
                  stageProgress: activeStageProgress,
                  lifetimeSessions: activeGrowth.lifetimeSessions,
                  currentStreak: activeGrowth.currentStreak,
                  longestStreak: activeGrowth.longestStreak,
                  lifetimeChapters: activeGrowth.lifetimeChapters,
                  goalTitle: activeGoals.length > 1 || !activeGoal.isDefault
                      ? activeGoal.title
                      : null,
                  goalPalette: activeGoals.length > 1 || !activeGoal.isDefault
                      ? activePalette
                      : null,
                ),

                const SizedBox(height: AppSpacing.lg),

                if (appState.isReminderSnoozeActiveToday) ...[
                  _ActiveReminderSnoozeCard(
                    snoozeMinutes: appState.settings.reminderSnoozeMinutes,
                    onSnooze: () async {
                      final minutes = appState.settings.reminderSnoozeMinutes;
                      final snoozed = await ref
                          .read(mustardSeedProvider.notifier)
                          .snoozeReminderNow(snoozeMinutes: minutes);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            snoozed
                                ? l10n.homeReminderSnoozed(
                                    _formatSnoozeMinutes(l10n, minutes),
                                  )
                                : l10n.homeReminderSnoozeFailed,
                          ),
                        ),
                      );
                    },
                    onDismiss: () async {
                      await ref
                          .read(mustardSeedProvider.notifier)
                          .dismissReminderForToday();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(l10n.homeReminderDismissedToday),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Primary Today's Reading CTA
                if (todayAssignment != null)
                  DailyReadingCTA(
                    assignment: todayAssignment,
                    isCompleted: completedIdsForGoal.contains(
                      todayAssignment.id,
                    ),
                    isCompleting: _isCompleting,
                    onRead: () {
                      unawaited(
                        ref.read(analyticsServiceProvider).logEvent(
                          AnalyticsEventNames.assignmentOpened,
                          parameters: {
                            'assignment_id': todayAssignment.id,
                            'day': todayAssignment.day,
                            'section_id': todayAssignment.sectionId,
                            'source': ReadingEntrySource.gardenCta.value,
                            'is_completed': completedIdsForGoal.contains(
                              todayAssignment.id,
                            ),
                          },
                        ),
                      );
                      context.push(
                        '/reading/${activeGoal.id}/${todayAssignment.id}',
                      );
                    },
                    onListen: (!isSignLanguage && hasTodayAudio)
                        ? () => _openBibleMedia(todayAssignment, watch: false)
                        : null,
                    onWatch: isSignLanguage
                        ? () => _openBibleMedia(todayAssignment, watch: true)
                        : null,
                    onComplete: () => _completeReading(
                      todayAssignment,
                      goalId: activeGoal.id,
                    ),
                  ),

                if (resumeAssignment != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: Icon(
                        Icons.history_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        l10n.homeResumeDayTitle(
                          resumeAssignment.day,
                          resumeAssignment.displayTitle,
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(resumeAssignment.sectionTitle),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        unawaited(
                          ref.read(analyticsServiceProvider).logEvent(
                            AnalyticsEventNames.assignmentOpened,
                            parameters: {
                              'assignment_id': resumeAssignment.id,
                              'day': resumeAssignment.day,
                              'section_id': resumeAssignment.sectionId,
                              'source': ReadingEntrySource.gardenResume.value,
                              'is_completed': appState.isCompleted(
                                resumeAssignment.id,
                              ),
                            },
                          ),
                        );
                        context.push(
                          '/reading/${activeGoal.id}/${resumeAssignment.id}',
                        );
                      },
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.lg),

                // 7-day consistency visualization
                WeeklyProgress(readingHistory: appState.readingHistory),

                const SizedBox(height: AppSpacing.md),

                // Overall Active Goal Progress
                ReadingProgressCard(
                  completedCount: completedCount,
                  totalAssignments: totalAssignments,
                  lifetimeSessions: activeGrowth.lifetimeSessions,
                  onTap: () {
                    unawaited(
                      ref.read(analyticsServiceProvider).logEvent(
                        AnalyticsEventNames.gardenProgressCardTapped,
                        parameters: {'completed_count': completedCount},
                      ),
                    );
                    context.go('/plan');
                  },
                ),

                const SizedBox(height: AppSpacing.md),

                // Quiet optional Scripture reflection
                ScriptureVerseCard(onOpenVerse: _openScriptureReflection),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openScriptureReflection(ScriptureVerse verse) async {
    final service = ref.read(bibleResourceServiceProvider);
    final settings = ref.read(mustardSeedProvider).settings;
    final preferEmbedded = settings.preferEmbeddedReader;
    final bibleLanguage = settings.bibleLanguage;
    final bibleVersion = settings.bibleVersion;
    final analytics = ref.read(analyticsServiceProvider);
    unawaited(
      analytics.logEvent(
        AnalyticsEventNames.scriptureVerseOpened,
        parameters: {
          'book': verse.book,
          'chapter': verse.chapter,
          'bible_version': bibleVersion.id,
          'reader_type': preferEmbedded
              ? 'embedded_webview'
              : 'external_browser',
        },
      ),
    );
    final uri = service.buildReadingUri(
      book: verse.book,
      chapter: verse.chapter,
      language: bibleLanguage,
      version: bibleVersion,
    );
    if (preferEmbedded) {
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: 'bible_webview'),
          builder: (_) => TrustedBibleWebViewScreen(
            initialUri: uri,
            title: verse.reference,
            book: verse.book,
            chapter: verse.chapter,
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
          parameters: {'mode': 'verse', 'source': 'garden_verse_card'},
        ),
      );
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.homeVerseLinkError)),
      );
    }
  }

  Future<void> _openBibleMedia(
    ReadingAssignment assignment, {
    required bool watch,
  }) async {
    final service = ref.read(bibleResourceServiceProvider);
    final settings = ref.read(mustardSeedProvider).settings;
    final preferEmbedded = settings.preferEmbeddedReader;
    final bibleLanguage = settings.bibleLanguage;
    final analytics = ref.read(analyticsServiceProvider);
    final mode = watch ? 'watch' : 'listen';
    unawaited(
      analytics.logEvent(
        AnalyticsEventNames.bibleChapterOpened,
        parameters: {
          'assignment_id': assignment.id,
          'book': assignment.primaryBook,
          'chapter': assignment.primaryStartChapter,
          'mode': mode,
          'reader_type': preferEmbedded
              ? 'embedded_webview'
              : 'external_browser',
          'source': 'garden_cta',
        },
      ),
    );
    final uri = watch
        ? service.buildWatchingUri(
            book: assignment.primaryBook,
            chapter: assignment.primaryStartChapter,
            language: bibleLanguage,
          )
        : service.buildListeningUri(
            book: assignment.primaryBook,
            chapter: assignment.primaryStartChapter,
            language: bibleLanguage,
          );
    if (preferEmbedded) {
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: 'bible_webview'),
          builder: (_) => TrustedBibleWebViewScreen(
            initialUri: uri,
            title:
                '${assignment.primaryBook} ${assignment.primaryStartChapter}',
            assignment: assignment,
            book: assignment.primaryBook,
            chapter: assignment.primaryStartChapter,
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
          parameters: {'mode': mode, 'source': 'garden_cta'},
        ),
      );
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            watch
                ? context.l10n.homeVideoLinkError
                : context.l10n.homeAudioLinkError,
          ),
        ),
      );
    }
  }

  Future<void> _completeReading(
    ReadingAssignment assignment, {
    required String goalId,
  }) async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      final feedback = await ref
          .read(mustardSeedProvider.notifier)
          .completeAssignment(
            assignment,
            goalId: goalId,
            source: ReadingActionSource.gardenCta,
          );
      if (!mounted) return;
      if (!feedback.newlyCompleted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.homeReadingAlreadyCompleted)),
        );
        return;
      }

      final updated = ref.read(mustardSeedProvider);
      final updatedGoal = updated.goalById(goalId) ?? updated.activeGoal;
      final updatedPlan =
          ref.read(resolvedPlanForGoalProvider(goalId)).valueOrNull;
      final totalSessions = updatedGoal.isDefault
          ? null
          : updatedPlan?.totalAssignments;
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
      if (mounted) {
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
      name: 'HomeGardenScreen',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

String _formatSnoozeMinutes(AppLocalizations l10n, int minutes) {
  if (minutes % 60 == 0) {
    final hours = minutes ~/ 60;
    return l10n.durationHoursLong(hours);
  }
  return l10n.durationMinutesShort(minutes);
}

class _ActiveReminderSnoozeCard extends StatelessWidget {
  const _ActiveReminderSnoozeCard({
    required this.snoozeMinutes,
    required this.onSnooze,
    required this.onDismiss,
  });

  final int snoozeMinutes;
  final VoidCallback onSnooze;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final intervalLabel = _formatSnoozeMinutes(l10n, snoozeMinutes);

    return Card(
      key: const Key('active_reminder_snooze_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.homeActiveReminderTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.homeActiveReminderBody(intervalLabel),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: onDismiss,
                    child: Text(l10n.homeDismissToday),
                  ),
                  OutlinedButton.icon(
                    onPressed: onSnooze,
                    icon: const Icon(Icons.snooze_rounded, size: 18),
                    label: Text(l10n.homeSnoozeAction(intervalLabel)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
