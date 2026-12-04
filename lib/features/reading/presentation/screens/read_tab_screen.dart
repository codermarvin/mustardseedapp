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
    final planAsync = ref.watch(readingPlanProvider);
    final appState = ref.watch(mustardSeedProvider);

    return planAsync.when(
      loading: () => Scaffold(
        body: LoadingState(label: l10n.readTabLoadingLabel),
      ),
      error: (err, _) => Scaffold(
        body: EmptyState(
          icon: Icons.menu_book_outlined,
          title: l10n.readTabLoadErrorTitle,
          message: l10n.commonErrorMessage('$err'),
        ),
      ),
      data: (plan) {
        final lastOpenedId = appState.settings.lastOpenedAssignmentId;
        final resolved =
            (lastOpenedId != null ? plan.assignmentById(lastOpenedId) : null) ??
            plan.nextIncompleteAssignment(appState.completedAssignmentIds);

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
          key: ValueKey('read_tab_${resolved.id}'),
          assignmentId: resolved.id,
          isPrimaryTab: true,
        );
      },
    );
  }
}
