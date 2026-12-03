import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/botanical_states.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import 'reading_detail_screen.dart';

/// Primary Read tab destination that opens the user's current or last-opened
/// Bible reading assignment directly, without requiring a separate push.
class ReadTabScreen extends ConsumerWidget {
  const ReadTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(readingPlanProvider);
    final appState = ref.watch(mustardSeedProvider);

    return planAsync.when(
      loading: () => const Scaffold(
        body: LoadingState(label: 'Preparing today\'s reading...'),
      ),
      error: (err, _) => Scaffold(
        body: EmptyState(
          icon: Icons.menu_book_outlined,
          title: 'Unable to load reading',
          message: 'Error: $err',
        ),
      ),
      data: (plan) {
        final lastOpenedId = appState.settings.lastOpenedAssignmentId;
        final resolved =
            (lastOpenedId != null ? plan.assignmentById(lastOpenedId) : null) ??
            plan.nextIncompleteAssignment(appState.completedAssignmentIds);

        if (resolved == null) {
          return const Scaffold(
            body: EmptyState(
              icon: Icons.auto_stories_outlined,
              title: 'No reading assignment available',
              message: 'Open the Plan tab to explore the one-year schedule.',
            ),
          );
        }

        return ReadingDetailScreen(
          key: ValueKey('read_tab_${resolved.id}'),
          assignmentId: resolved.id,
          isPrimaryTab: true,
        );
      },
    );
  }
}
