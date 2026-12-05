import 'package:flutter/foundation.dart';

import '../../../../core/theme/goal_colors.dart';
import '../../../garden/domain/plant_species.dart';

/// How a [ReadingGoal]'s reading assignments are sourced.
enum GoalSourceType {
  /// The default bundled 364-day One-Year Bible Reading Schedule (`sbr_one_year`).
  fullOneYearPlan('full_one_year_plan'),

  /// User-selected subset of sections from `bible_reading_schedule.json` in custom order.
  planSections('plan_sections'),

  /// User-selected canonical Bible books in custom order, chunked by [ReadingGoal.chaptersPerDay].
  bibleBooks('bible_books');

  const GoalSourceType(this.id);

  final String id;

  static GoalSourceType fromId(String? raw) {
    for (final value in GoalSourceType.values) {
      if (value.id == raw) return value;
    }
    return GoalSourceType.fullOneYearPlan;
  }

  static bool isValidId(String raw) =>
      GoalSourceType.values.any((value) => value.id == raw);
}

/// Persistent user reading goal with its own plant, accent color, and reading sequence.
@immutable
class ReadingGoal {
  const ReadingGoal({
    required this.id,
    required this.title,
    required this.sourceType,
    this.orderedItemIds = const [],
    this.chaptersPerDay = defaultChaptersPerDay,
    this.plantSpeciesId = 'mustard_seed',
    this.colorId = GoalColors.defaultColorId,
    required this.createdAt,
    this.archivedAt,
    this.sortOrder = 0,
    this.isDefault = false,
  });

  static const String defaultOneYearGoalId = 'goal_sbr_one_year';
  static const String defaultOneYearTitle = 'One-Year Bible';
  static const int defaultChaptersPerDay = 3;
  static const int minChaptersPerDay = 1;
  static const int maxChaptersPerDay = 10;
  static const int maxTitleLength = 60;

  factory ReadingGoal.defaultOneYear({DateTime? createdAt}) => ReadingGoal(
    id: defaultOneYearGoalId,
    title: defaultOneYearTitle,
    sourceType: GoalSourceType.fullOneYearPlan,
    orderedItemIds: const [],
    chaptersPerDay: defaultChaptersPerDay,
    plantSpeciesId: PlantSpecies.defaultSpecies.id,
    colorId: GoalColors.defaultColorId,
    createdAt: createdAt ?? DateTime.now(),
    sortOrder: 0,
    isDefault: true,
  );

  final String id;
  final String title;
  final GoalSourceType sourceType;

  /// Ordered section IDs (for [GoalSourceType.planSections]) or canonical Bible
  /// book names (for [GoalSourceType.bibleBooks]). Empty for [GoalSourceType.fullOneYearPlan].
  final List<String> orderedItemIds;

  /// Daily chapter chunk size for [GoalSourceType.bibleBooks] (clamped 1..10).
  final int chaptersPerDay;

  final String plantSpeciesId;
  final String colorId;
  final DateTime createdAt;
  final DateTime? archivedAt;
  final int sortOrder;
  final bool isDefault;

  bool get isArchived => archivedAt != null;
  bool get isActive => archivedAt == null;
  PlantSpecies get plantSpecies => PlantSpecies.fromId(plantSpeciesId);
  GoalColorOption get colorOption => GoalColors.byId(colorId);

  /// Whether this goal uses SBR-based sections that carry historical/chronological markers.
  bool get supportsSbrMarkers =>
      sourceType == GoalSourceType.fullOneYearPlan ||
      sourceType == GoalSourceType.planSections;

  ReadingGoal copyWith({
    String? title,
    GoalSourceType? sourceType,
    List<String>? orderedItemIds,
    int? chaptersPerDay,
    String? plantSpeciesId,
    String? colorId,
    DateTime? archivedAt,
    bool clearArchivedAt = false,
    int? sortOrder,
    bool? isDefault,
  }) => ReadingGoal(
    id: id,
    title: title ?? this.title,
    sourceType: sourceType ?? this.sourceType,
    orderedItemIds: orderedItemIds ?? this.orderedItemIds,
    chaptersPerDay: (chaptersPerDay ?? this.chaptersPerDay).clamp(
      minChaptersPerDay,
      maxChaptersPerDay,
    ),
    plantSpeciesId: plantSpeciesId ?? this.plantSpeciesId,
    colorId: colorId ?? this.colorId,
    createdAt: createdAt,
    archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
    sortOrder: sortOrder ?? this.sortOrder,
    isDefault: isDefault ?? this.isDefault,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'sourceType': sourceType.id,
    'orderedItemIds': orderedItemIds,
    'chaptersPerDay': chaptersPerDay,
    'plantSpeciesId': plantSpeciesId,
    'colorId': colorId,
    'createdAt': createdAt.toIso8601String(),
    'archivedAt': archivedAt?.toIso8601String(),
    'sortOrder': sortOrder,
    'isDefault': isDefault,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReadingGoal &&
          id == other.id &&
          title == other.title &&
          sourceType == other.sourceType &&
          listEquals(orderedItemIds, other.orderedItemIds) &&
          chaptersPerDay == other.chaptersPerDay &&
          plantSpeciesId == other.plantSpeciesId &&
          colorId == other.colorId &&
          createdAt == other.createdAt &&
          archivedAt == other.archivedAt &&
          sortOrder == other.sortOrder &&
          isDefault == other.isDefault;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    sourceType,
    Object.hashAll(orderedItemIds),
    chaptersPerDay,
    plantSpeciesId,
    colorId,
    createdAt,
    archivedAt,
    sortOrder,
    isDefault,
  );
}
