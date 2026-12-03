import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/book_group_colors.dart';
import '../../../bible/presentation/screens/trusted_bible_webview_screen.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../../reading_plan/domain/entities/reading_assignment.dart';

class ReadingDetailScreen extends ConsumerStatefulWidget {
  const ReadingDetailScreen({super.key, required this.assignmentId});

  final String assignmentId;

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
    } finally {
      if (mounted) {
        setState(() => _isCompleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(readingPlanProvider);
    final appState = ref.watch(mustardSeedProvider);
    final theme = Theme.of(context);

    if (!_reflectionLoaded) {
      _reflectionController.text =
          appState.reflectionFor(widget.assignmentId)?.content ?? '';
      _reflectionLoaded = true;
    }

    return planAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Reading')),
        body: Center(child: Text('Error: $err')),
      ),
      data: (plan) {
        final assignment = plan.assignmentById(widget.assignmentId);
        if (assignment == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Reading Not Found')),
            body: const Center(
              child: Text('This assignment could not be found.'),
            ),
          );
        }

        final prev = plan.previousAssignment(assignment.id);
        final next = plan.nextAssignment(assignment.id);
        final isCompleted = appState.isCompleted(assignment.id);
        final isBookmarked = appState.isBookmarked(assignment.id);
        final fontSize = appState.settings.readingFontSize.clamp(14.0, 26.0);
        final palette = BookGroupColors.forSectionId(
          assignment.sectionId,
          theme.brightness,
        );
        final baseCardColor =
            theme.cardTheme.color ?? theme.colorScheme.surface;

        return Scaffold(
          appBar: AppBar(
            title: Text('Day ${assignment.day}'),
            actions: [
              IconButton(
                tooltip: isBookmarked ? 'Remove Bookmark' : 'Add Bookmark',
                icon: Icon(
                  isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isBookmarked ? AppColors.mustardGold : null,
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
                  theme.brightness == Brightness.dark
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
                onPressed: () {
                  final nextMode = theme.brightness == Brightness.dark
                      ? 'light'
                      : 'dark';
                  ref
                      .read(mustardSeedProvider.notifier)
                      .updateThemeMode(nextMode);
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              // Assignment header card
              Card(
                clipBehavior: Clip.antiAlias,
                color: palette.tintedCardColor(baseCardColor, theme.brightness),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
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
                      padding: const EdgeInsets.fromLTRB(22, 20, 20, 20),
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
                              borderRadius: BorderRadius.circular(12),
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
                          const SizedBox(height: 10),
                          Text(
                            assignment.displayTitle,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: fontSize + 6,
                            ),
                          ),
                          const SizedBox(height: 8),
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
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () => _openChapter(
                                    book: assignment.primaryBook,
                                    chapter: assignment.primaryStartChapter,
                                    listen: false,
                                  ),
                                  icon: const Icon(
                                    Icons.menu_book_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Read on WOL'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _openChapter(
                                    book: assignment.primaryBook,
                                    chapter: assignment.primaryStartChapter,
                                    listen: true,
                                  ),
                                  icon: const Icon(
                                    Icons.headphones_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Listen'),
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

              const SizedBox(height: 16),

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
                      const SizedBox(height: 10),
                      ...assignment.readings.map((reading) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reading.formattedLabel,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: fontSize - 2,
                                ),
                              ),
                              const SizedBox(height: 6),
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
                        'Text and audio open from the official Watchtower Online Library (wol.jw.org / jw.org) to respect copyright.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Text size preference card
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.text_fields_rounded, size: 20),
                      const SizedBox(width: 10),
                      const Text('Text Size'),
                      Expanded(
                        child: Slider(
                          value: fontSize,
                          min: 14,
                          max: 26,
                          divisions: 6,
                          label: '${fontSize.round()}',
                          onChanged: (v) => ref
                              .read(mustardSeedProvider.notifier)
                              .updateReadingFontSize(v),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Personal reflection saved to Hive
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personal Reflection',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _reflectionController,
                        maxLines: 4,
                        style: TextStyle(fontSize: fontSize - 2),
                        decoration: const InputDecoration(
                          hintText:
                              'Write a private thought or takeaway (stored locally on your device)...',
                          border: OutlineInputBorder(),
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

              const SizedBox(height: 20),

              // Completion CTA
              FilledButton.icon(
                onPressed: (isCompleted || _isCompleting)
                    ? null
                    : () => _markCompleted(assignment),
                icon: Icon(
                  isCompleted ? Icons.check_circle_rounded : Icons.eco_rounded,
                ),
                label: Text(
                  isCompleted
                      ? 'Reading Completed'
                      : (_isCompleting
                            ? 'Completing...'
                            : 'Complete Reading & Nourish Seed'),
                ),
              ),

              const SizedBox(height: 14),

              // Prev / Next day navigation
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: prev == null
                          ? null
                          : () =>
                                context.pushReplacement('/reading/${prev.id}'),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: Text(prev == null ? 'Start' : 'Day ${prev.day}'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: next == null
                          ? null
                          : () =>
                                context.pushReplacement('/reading/${next.id}'),
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(next == null ? 'End' : 'Day ${next.day}'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
