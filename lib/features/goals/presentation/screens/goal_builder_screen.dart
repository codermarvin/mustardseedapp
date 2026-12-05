import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/analytics/analytics_events.dart';
import '../../../../core/theme/book_group_colors.dart';
import '../../../../core/theme/design_tokens.dart';
import '../../../../core/theme/goal_colors.dart';
import '../../../../core/widgets/botanical_states.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../bible/domain/bible_book_catalog.dart';
import '../../../garden/domain/growth_engine.dart';
import '../../../garden/domain/plant_species.dart';
import '../../../garden/presentation/widgets/mustard_plant_canvas.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../../reading_plan/domain/entities/reading_plan.dart';
import '../../domain/entities/reading_goal.dart';
import '../../domain/goal_plan_resolver.dart';

enum _BookTestamentFilter { all, hebrew, greek }

/// Three-step wizard for creating or editing a custom [ReadingGoal].
class GoalBuilderScreen extends ConsumerStatefulWidget {
  const GoalBuilderScreen({super.key, this.goalId});

  final String? goalId;

  bool get isEditing => goalId != null;

  @override
  ConsumerState<GoalBuilderScreen> createState() => _GoalBuilderScreenState();
}

class _GoalBuilderScreenState extends ConsumerState<GoalBuilderScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bookSearchController = TextEditingController();

  int _step = 0;
  GoalSourceType _sourceType = GoalSourceType.planSections;
  List<String> _selectedIds = [];
  int _chaptersPerDay = ReadingGoal.defaultChaptersPerDay;
  String _plantSpeciesId = PlantSpecies.defaultSpecies.id;
  String _colorId = GoalColors.defaultColorId;
  bool _titleManuallyEdited = false;
  bool _saving = false;
  _BookTestamentFilter _testamentFilter = _BookTestamentFilter.all;
  ReadingGoal? _editingGoal;

  @override
  void initState() {
    super.initState();
    final editId = widget.goalId;
    if (editId != null) {
      final existing = ref.read(mustardSeedProvider).goalById(editId);
      if (existing != null && !existing.isDefault) {
        _editingGoal = existing;
        _sourceType = existing.sourceType == GoalSourceType.fullOneYearPlan
            ? GoalSourceType.planSections
            : existing.sourceType;
        _selectedIds = List<String>.from(existing.orderedItemIds);
        _chaptersPerDay = existing.chaptersPerDay;
        _plantSpeciesId = existing.plantSpeciesId;
        _colorId = existing.colorId;
        _titleController.text = existing.title;
        _titleManuallyEdited = true;
      }
    }
    unawaited(
      ref.read(analyticsServiceProvider).logEvent(
        AnalyticsEventNames.goalBuilderStepViewed,
        parameters: {
          'step_index': 1,
          'step_name': _stepNames[0],
          'mode': widget.isEditing ? 'edit' : 'create',
          'source_type': _sourceType.id,
        },
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bookSearchController.dispose();
    super.dispose();
  }

  static const List<String> _stepNames = ['readings', 'order', 'seed_color'];

  void _goToStep(int nextStep) {
    if (nextStep == _step || nextStep < 0 || nextStep >= _stepNames.length) {
      return;
    }
    setState(() => _step = nextStep);
    unawaited(
      ref.read(analyticsServiceProvider).logEvent(
        AnalyticsEventNames.goalBuilderStepViewed,
        parameters: {
          'step_index': nextStep + 1,
          'step_name': _stepNames[nextStep],
          'mode': widget.isEditing ? 'edit' : 'create',
          'source_type': _sourceType.id,
        },
      ),
    );
  }

  void _syncSuggestedTitle(ReadingPlan basePlan) {
    if (_titleManuallyEdited) return;
    if (_selectedIds.isEmpty) {
      _titleController.text = '';
      return;
    }
    final l10n = context.l10n;
    if (_sourceType == GoalSourceType.planSections) {
      final titles = {for (final s in basePlan.sections) s.id: s.title};
      final first = titles[_selectedIds.first] ?? _selectedIds.first;
      if (_selectedIds.length == 1) {
        _titleController.text = first;
      } else {
        _titleController.text = l10n.goalBuilderSuggestedTitleMore(
          first,
          _selectedIds.length - 1,
        );
      }
    } else {
      if (_selectedIds.length <= 3) {
        _titleController.text = _selectedIds.join(', ');
      } else {
        _titleController.text = l10n.goalBuilderSuggestedTitleMore(
          _selectedIds.take(2).join(', '),
          _selectedIds.length - 2,
        );
      }
    }
  }

  void _switchSourceType(GoalSourceType next, ReadingPlan basePlan) {
    if (_sourceType == next) return;
    setState(() {
      _sourceType = next;
      _selectedIds = [];
      _syncSuggestedTitle(basePlan);
    });
  }

  void _toggleItem(String id, ReadingPlan basePlan) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
      _syncSuggestedTitle(basePlan);
    });
  }

  void _sortCanonical(ReadingPlan basePlan) {
    setState(() {
      if (_sourceType == GoalSourceType.planSections) {
        final order = {
          for (var i = 0; i < basePlan.sections.length; i++)
            basePlan.sections[i].id: i,
        };
        _selectedIds.sort(
          (a, b) => (order[a] ?? 999).compareTo(order[b] ?? 999),
        );
      } else {
        _selectedIds.sort(
          (a, b) => BibleBookCatalog.canonicalOrderIndex(
            a,
          ).compareTo(BibleBookCatalog.canonicalOrderIndex(b)),
        );
      }
    });
  }

  void _reverseOrder() {
    setState(() {
      _selectedIds = _selectedIds.reversed.toList();
    });
  }

  Future<void> _saveGoal(ReadingPlan basePlan) async {
    if (_saving || _selectedIds.isEmpty) return;
    if (widget.isEditing && _editingGoal == null) return;
    setState(() => _saving = true);
    try {
      final controller = ref.read(mustardSeedProvider.notifier);
      final title = _titleController.text.trim().isEmpty
          ? context.l10n.goalBuilderDefaultTitle
          : _titleController.text.trim();
      if (_editingGoal != null) {
        await controller.updateGoal(
          _editingGoal!.copyWith(
            title: title,
            sourceType: _sourceType,
            orderedItemIds: List<String>.unmodifiable(_selectedIds),
            chaptersPerDay: _chaptersPerDay,
            plantSpeciesId: _plantSpeciesId,
            colorId: _colorId,
          ),
        );
      } else {
        await controller.createGoal(
          title: title,
          sourceType: _sourceType,
          orderedItemIds: List<String>.unmodifiable(_selectedIds),
          chaptersPerDay: _chaptersPerDay,
          plantSpeciesId: _plantSpeciesId,
          colorId: _colorId,
          setActive: true,
        );
      }
      if (!mounted) return;
      context.pop(true);
    } catch (error, stackTrace) {
      developer.log(
        jsonEncode({
          'timestamp': DateTime.now().toUtc().toIso8601String(),
          'level': 'error',
          'message': 'Failed to save reading goal',
          'errorType': error.runtimeType.toString(),
          'errorMessage': error.toString(),
        }),
        name: 'GoalBuilderScreen',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.commonPleaseTryAgain)),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (widget.isEditing && _editingGoal == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.goalBuilderEditTitle)),
        body: EmptyState(
          icon: Icons.eco_outlined,
          title: l10n.goalsLoadErrorTitle,
          message: l10n.commonPleaseTryAgain,
          actionLabel: l10n.commonBack,
          onAction: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/goals');
            }
          },
        ),
      );
    }
    final planAsync = ref.watch(readingPlanProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? l10n.goalBuilderEditTitle : l10n.goalBuilderNewTitle,
        ),
      ),
      body: planAsync.when(
        loading: () => LoadingState(label: l10n.planLoadingLabel),
        error: (err, _) => EmptyState(
          icon: Icons.menu_book_outlined,
          title: l10n.goalBuilderLoadErrorTitle,
          message: l10n.commonPleaseTryAgain,
          actionLabel: l10n.commonRetry,
          onAction: () => ref.invalidate(readingPlanProvider),
        ),
        data: (basePlan) {
          final estChapters = GoalPlanResolver.estimateChapterCount(
            sourceType: _sourceType,
            orderedItemIds: _selectedIds,
            basePlan: basePlan,
          );
          final estDays = GoalPlanResolver.estimateAssignmentCount(
            sourceType: _sourceType,
            orderedItemIds: _selectedIds,
            chaptersPerDay: _chaptersPerDay,
            basePlan: basePlan,
          );

          return Column(
            children: [
              // Step progress header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    _StepChip(
                      index: 0,
                      current: _step,
                      label: l10n.goalBuilderStepReadings,
                      onTap: () => _goToStep(0),
                    ),
                    const SizedBox(width: 8),
                    _StepChip(
                      index: 1,
                      current: _step,
                      label: l10n.goalBuilderStepOrder,
                      onTap: _selectedIds.isNotEmpty ? () => _goToStep(1) : null,
                    ),
                    const SizedBox(width: 8),
                    _StepChip(
                      index: 2,
                      current: _step,
                      label: l10n.goalBuilderStepSeedColor,
                      onTap: _selectedIds.isNotEmpty ? () => _goToStep(2) : null,
                    ),
                  ],
                ),
              ),

              Expanded(
                child: switch (_step) {
                  0 => _buildStep1Content(context, basePlan),
                  1 => _buildStep2Order(context, basePlan),
                  _ => _buildStep3SeedAndColor(
                    context,
                    estChapters: estChapters,
                    estDays: estDays,
                  ),
                },
              ),

              // Bottom summary & action bar
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: theme.colorScheme.outlineVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_selectedIds.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              l10n.goalBuilderSelectedCount(_selectedIds.length),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              l10n.goalBuilderEstimateSummary(
                                estChapters,
                                estDays,
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      Row(
                        children: [
                          if (_step > 0) ...[
                            OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => _goToStep(_step - 1),
                              child: Text(l10n.commonBack),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: FilledButton(
                              onPressed: (_selectedIds.isEmpty || _saving)
                                  ? null
                                  : () {
                                      if (_step < 2) {
                                        _goToStep(_step + 1);
                                      } else {
                                        _saveGoal(basePlan);
                                      }
                                    },
                              child: _saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text(
                                      _step < 2
                                          ? l10n.commonNext
                                          : (widget.isEditing
                                                ? l10n.goalBuilderSaveChanges
                                                : l10n.goalBuilderPlantGoal),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStep1Content(BuildContext context, ReadingPlan basePlan) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final query = _bookSearchController.text.trim().toLowerCase();

    final filteredBooks = BibleBookCatalog.books.where((book) {
      if (_testamentFilter == _BookTestamentFilter.hebrew &&
          book.testament != BibleTestament.hebrewScriptures) {
        return false;
      }
      if (_testamentFilter == _BookTestamentFilter.greek &&
          book.testament != BibleTestament.greekScriptures) {
        return false;
      }
      if (query.isNotEmpty && !book.name.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        // Goal title
        TextField(
          controller: _titleController,
          maxLength: ReadingGoal.maxTitleLength,
          onChanged: (_) => _titleManuallyEdited = true,
          decoration: InputDecoration(
            labelText: l10n.goalBuilderNameLabel,
            hintText: l10n.goalBuilderNameHint,
            border: const OutlineInputBorder(),
            counterText: '',
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Source type segmented selector
        SegmentedButton<GoalSourceType>(
          segments: [
            ButtonSegment<GoalSourceType>(
              value: GoalSourceType.planSections,
              icon: const Icon(Icons.view_agenda_outlined, size: 18),
              label: Text(l10n.goalBuilderSourceSections),
            ),
            ButtonSegment<GoalSourceType>(
              value: GoalSourceType.bibleBooks,
              icon: const Icon(Icons.menu_book_outlined, size: 18),
              label: Text(l10n.goalBuilderSourceBooks),
            ),
          ],
          selected: {_sourceType},
          onSelectionChanged: (selection) =>
              _switchSourceType(selection.first, basePlan),
        ),
        const SizedBox(height: AppSpacing.md),

        if (_sourceType == GoalSourceType.planSections) ...[
          Text(
            l10n.goalBuilderPickSectionsPrompt,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final section in basePlan.sections)
            _buildSectionTile(context, section, basePlan),
        ] else ...[
          // Daily pace stepper
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.goalBuilderDailyPaceTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          l10n.goalBuilderChaptersPerDay(_chaptersPerDay),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _chaptersPerDay > ReadingGoal.minChaptersPerDay
                        ? () => setState(() => _chaptersPerDay -= 1)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Text(
                    '$_chaptersPerDay',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    onPressed: _chaptersPerDay < ReadingGoal.maxChaptersPerDay
                        ? () => setState(() => _chaptersPerDay += 1)
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Book search & testament filter
          TextField(
            controller: _bookSearchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l10n.goalBuilderSearchBooksHint,
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _bookSearchController.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _bookSearchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear_rounded, size: 18),
                    )
                  : null,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.goalBuilderFilterAllBooks),
                selected: _testamentFilter == _BookTestamentFilter.all,
                onSelected: (_) =>
                    setState(() => _testamentFilter = _BookTestamentFilter.all),
              ),
              ChoiceChip(
                label: Text(l10n.goalBuilderFilterHebrewBooks),
                selected: _testamentFilter == _BookTestamentFilter.hebrew,
                onSelected: (_) => setState(
                  () => _testamentFilter = _BookTestamentFilter.hebrew,
                ),
              ),
              ChoiceChip(
                label: Text(l10n.goalBuilderFilterGreekBooks),
                selected: _testamentFilter == _BookTestamentFilter.greek,
                onSelected: (_) => setState(
                  () => _testamentFilter = _BookTestamentFilter.greek,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final book in filteredBooks)
            CheckboxListTile(
              value: _selectedIds.contains(book.name),
              onChanged: (_) => _toggleItem(book.name, basePlan),
              title: Text(book.name),
              subtitle: Text(l10n.commonChaptersCount(book.chapterCount)),
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
            ),
        ],
      ],
    );
  }

  Widget _buildSectionTile(
    BuildContext context,
    dynamic section,
    ReadingPlan basePlan,
  ) {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    final palette = BookGroupColors.forSectionId(section.id as String, brightness);
    final selected = _selectedIds.contains(section.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: CheckboxListTile(
        value: selected,
        onChanged: (_) => _toggleItem(section.id as String, basePlan),
        title: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: palette.accent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                section.title as String,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(left: 18),
          child: Text(
            l10n.goalBuilderReadingDaysCount(
              (section.assignments as List).length,
            ),
          ),
        ),
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
  }

  Widget _buildStep2Order(BuildContext context, ReadingPlan basePlan) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sectionTitles = {
      for (final s in basePlan.sections) s.id: s.title,
    };
    final sectionDays = {
      for (final s in basePlan.sections) s.id: s.assignments.length,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.goalBuilderOrderPrompt,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _sortCanonical(basePlan),
                icon: const Icon(Icons.sort_rounded, size: 16),
                label: Text(l10n.goalBuilderOrderCanonical),
              ),
              TextButton.icon(
                onPressed: _reverseOrder,
                icon: const Icon(Icons.swap_vert_rounded, size: 16),
                label: Text(l10n.goalBuilderOrderReverse),
              ),
            ],
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: _selectedIds.length,
            onReorderItem: (oldIndex, newIndex) {
              setState(() {
                final item = _selectedIds.removeAt(oldIndex);
                _selectedIds.insert(newIndex, item);
              });
            },
            itemBuilder: (context, index) {
              final id = _selectedIds[index];
              final label = _sourceType == GoalSourceType.planSections
                  ? (sectionTitles[id] ?? id)
                  : id;
              final subtitle = _sourceType == GoalSourceType.planSections
                  ? l10n.goalBuilderReadingDaysCount(sectionDays[id] ?? 0)
                  : l10n.commonChaptersCount(
                      BibleBookCatalog.byName(id)?.chapterCount ?? 0,
                    );

              return Card(
                key: ValueKey('order_$id'),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      '${index + 1}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  title: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(subtitle),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_selectedIds.length > 1)
                        IconButton(
                          tooltip: l10n.commonRemove,
                          onPressed: () {
                            setState(() {
                              _selectedIds.removeAt(index);
                            });
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ReorderableDragStartListener(
                        index: index,
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(Icons.drag_handle_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStep3SeedAndColor(
    BuildContext context, {
    required int estChapters,
    required int estDays,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final palette = GoalColors.resolve(_colorId, theme.brightness);
    final previewTitle = _titleController.text.trim().isEmpty
        ? l10n.goalBuilderDefaultTitle
        : _titleController.text.trim();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        // Live mini plant preview card
        Card(
          color: palette.tintedCardColor(
            theme.colorScheme.surface,
            theme.brightness,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadii.heroCard,
            side: BorderSide(color: palette.border, width: 1.5),
          ),
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Row(
              children: [
                MustardPlantCanvas(
                  stage: GrowthStage.sprout,
                  condition: PlantCondition.healthy,
                  stageProgress: 0.45,
                  lifetimeSessions: 7,
                  size: 88,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: AppRadii.fullPill,
                        ),
                        child: Text(
                          PlantSpecies.fromId(
                            _plantSpeciesId,
                          ).localizedName(l10n),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        previewTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.editorialHeading(
                          context,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.goalBuilderEstimateSummary(estChapters, estDays),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Plant species picker
        Text(
          l10n.goalBuilderChoosePlantTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final species in PlantSpecies.values)
          Card(
            child: ListTile(
              onTap: () => setState(() => _plantSpeciesId = species.id),
              leading: Icon(
                _plantSpeciesId == species.id
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: palette.accent,
              ),
              title: Text(
                species.localizedName(l10n),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(species.localizedSubtitle(l10n)),
              trailing: Icon(Icons.eco_rounded, color: palette.accent),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),

        // Goal color swatches
        Text(
          l10n.goalBuilderAssignColorTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final option in GoalColors.options)
              _ColorSwatchChip(
                option: option,
                selected: option.id == _colorId,
                onTap: () => setState(() => _colorId = option.id),
              ),
          ],
        ),
      ],
    );
  }
}

class _StepChip extends StatelessWidget {
  const _StepChip({
    required this.index,
    required this.current,
    required this.label,
    required this.onTap,
  });

  final int index;
  final int current;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = index == current;
    final isDone = index < current;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.fullPill,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            color: isActive
                ? theme.colorScheme.primaryContainer
                : (isDone
                      ? theme.colorScheme.secondaryContainer.withValues(
                          alpha: 0.6,
                        )
                      : theme.colorScheme.surfaceContainerLow),
            borderRadius: AppRadii.fullPill,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              color: isActive
                  ? theme.colorScheme.onPrimaryContainer
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorSwatchChip extends StatelessWidget {
  const _ColorSwatchChip({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final GoalColorOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolved = option.resolved(theme.brightness);

    return Material(
      color: selected ? resolved.surface : theme.colorScheme.surfaceContainerLow,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected
              ? resolved.accent
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: selected ? 1.8 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: resolved.accent,
                  shape: BoxShape.circle,
                ),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 12,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Text(
                option.localizedLabel(context.l10n),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected
                      ? resolved.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
