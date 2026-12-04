import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../core/widgets/completion_celebration.dart';
import '../../../../core/widgets/daily_reading_cta.dart';
import '../../../../core/widgets/garden_growth_card.dart';
import '../../../../core/widgets/reading_progress_card.dart';
import '../../../../core/widgets/scripture_verse_card.dart';
import '../../../../core/widgets/weekly_progress.dart';
import '../../../bible/presentation/screens/trusted_bible_webview_screen.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../../reading_plan/domain/entities/reading_assignment.dart';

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
      ref.read(mustardSeedProvider.notifier).evaluateCurrentDate();
    }
  }

  String _timeGreeting(String displayName) {
    final hour = DateTime.now().hour;
    final base = hour < 12
        ? 'Good morning'
        : (hour < 17 ? 'Good afternoon' : 'Good evening');
    final trimmed = displayName.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'reader') {
      return base;
    }
    return '$base, $trimmed';
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(mustardSeedProvider);
    final planAsync = ref.watch(readingPlanProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppHeader(
        subtitle: _timeGreeting(appState.profile.displayName),
        title: 'Mustard Seed',
        useEditorialSerif: true,
        streak: appState.growthState.currentStreak,
        onSettingsTap: () => context.push('/settings'),
      ),
      body: planAsync.when(
        loading: () => const LoadingState(label: 'Tending your garden...'),
        error: (err, _) => EmptyState(
          icon: Icons.eco_outlined,
          title: 'Unable to load reading schedule',
          message: '$err',
          actionLabel: 'Retry',
          onAction: () => ref.invalidate(readingPlanProvider),
        ),
        data: (plan) {
          final todayAssignment = plan.nextIncompleteAssignment(
            appState.completedAssignmentIds,
          );
          final totalAssignments = plan.totalAssignments;
          final completedCount = appState.completedAssignmentIds.length;

          final lastOpenedId = appState.settings.lastOpenedAssignmentId;
          final resumeAssignment =
              (lastOpenedId != null &&
                  todayAssignment != null &&
                  lastOpenedId != todayAssignment.id)
              ? plan.assignmentById(lastOpenedId)
              : null;

          return RefreshIndicator(
            onRefresh: () async {
              ref.read(mustardSeedProvider.notifier).evaluateCurrentDate();
              ref.invalidate(readingPlanProvider);
            },
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: [
                // Visual centerpiece: The evolving Mustard Plant
                GardenGrowthCard(
                  stage: appState.growthStage,
                  condition: appState.plantCondition,
                  stageProgress: appState.stageProgress,
                  lifetimeSessions: appState.growthState.lifetimeSessions,
                  currentStreak: appState.growthState.currentStreak,
                  longestStreak: appState.growthState.longestStreak,
                  lifetimeChapters: appState.growthState.lifetimeChapters,
                ),

                const SizedBox(height: AppSpacing.lg),

                // Primary Today's Reading CTA
                if (todayAssignment != null)
                  DailyReadingCTA(
                    assignment: todayAssignment,
                    isCompleted: appState.isCompleted(todayAssignment.id),
                    isCompleting: _isCompleting,
                    onRead: () =>
                        context.push('/reading/${todayAssignment.id}'),
                    onListen: () => _openAudioListening(todayAssignment),
                    onComplete: () => _completeReading(todayAssignment),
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
                        'Resume Day ${resumeAssignment.day}: ${resumeAssignment.displayTitle}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(resumeAssignment.sectionTitle),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () =>
                          context.push('/reading/${resumeAssignment.id}'),
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.lg),

                // 7-day consistency visualization
                WeeklyProgress(readingHistory: appState.readingHistory),

                const SizedBox(height: AppSpacing.md),

                // Overall One-Year Schedule Progress
                ReadingProgressCard(
                  completedCount: completedCount,
                  totalAssignments: totalAssignments,
                  lifetimeSessions: appState.growthState.lifetimeSessions,
                  onTap: () => context.go('/plan'),
                ),

                const SizedBox(height: AppSpacing.md),

                // Quiet optional Scripture reflection
                ScriptureVerseCard(
                  onOpenVerse: _openScriptureReflection,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openScriptureReflection(ScriptureVerse verse) async {
    final service = ref.read(bibleResourceServiceProvider);
    final preferEmbedded = ref
        .read(mustardSeedProvider)
        .settings
        .preferEmbeddedReader;
    final uri = service.buildReadingUri(
      book: verse.book,
      chapter: verse.chapter,
    );
    if (preferEmbedded) {
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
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
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open wol.jw.org link. Check your browser settings.',
          ),
        ),
      );
    }
  }

  Future<void> _openAudioListening(ReadingAssignment assignment) async {
    final service = ref.read(bibleResourceServiceProvider);
    final preferEmbedded = ref
        .read(mustardSeedProvider)
        .settings
        .preferEmbeddedReader;
    final uri = service.buildListeningUri(
      book: assignment.primaryBook,
      chapter: assignment.primaryStartChapter,
    );
    if (preferEmbedded) {
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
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
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open external audio Bible link. Check your browser settings.',
          ),
        ),
      );
    }
  }

  Future<void> _completeReading(ReadingAssignment assignment) async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    try {
      final feedback = await ref
          .read(mustardSeedProvider.notifier)
          .completeAssignment(assignment);
      if (!mounted) return;
      if (!feedback.newlyCompleted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This reading is already completed.')),
        );
        return;
      }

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
}
