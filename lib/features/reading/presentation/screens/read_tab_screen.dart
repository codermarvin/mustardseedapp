import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/botanical_states.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import 'reading_detail_screen.dart';

/// Primary Read tab destination that opens the user's current or last-opened
/// Bible reading assignment directly, without requiring a separate push.
class ReadTabScreen extends ConsumerWidget {
  const ReadTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final appState = ref.watch(mustardSeedProvider);
    final activeGoal = appState.activeGoal;
    final planAsync = ref.watch(activeGoalPlanProvider);

    return planAsync.when(
      loading: () => Scaffold(
        body: LoadingState(label: l10n.readTabLoadingLabel),
      ),
      error: (err, stackTrace) {
        _logError('Failed to load reading schedule', err, stackTrace);
        return Scaffold(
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
        final completedIds = appState.completedAssignmentIdsForPlan(plan);
        final lastOpenedId = appState.settings.lastOpenedAssignmentForGoal(
          activeGoal.id,
        );
        final lastOpenedAssignment =
            (lastOpenedId != null && !completedIds.contains(lastOpenedId))
            ? plan.assignmentById(lastOpenedId)
            : null;
        final resolved =
            lastOpenedAssignment ?? plan.nextIncompleteAssignment(completedIds);

        if (resolved == null) {
          return Scaffold(
            body: EmptyState(
              icon: Icons.auto_stories_outlined,
              title: l10n.readTabNoAssignmentTitle,
              message: l10n.readTabNoAssignmentMessage,
            ),
          );
        }

        return ReadingDetailScreen(
          assignmentId: resolved.id,
          goalId: activeGoal.id,
          isPrimaryTab: true,
        );
      },
    );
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
      name: 'ReadTabScreen',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
