import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/entities/reading_assignment.dart';
import '../../domain/entities/reading_plan.dart';
import '../../domain/repositories/reading_plan_repository.dart';
import '../models/reading_plan_model.dart';

/// Loads and validates the static Bible reading schedule from bundled JSON.
///
/// JSON is the single source of truth for the static schedule; it is never
/// mutated or duplicated into Hive.
class JsonReadingPlanRepository implements ReadingPlanRepository {
  JsonReadingPlanRepository({
    AssetBundle? assetBundle,
    this.assetPath = defaultAssetPath,
  }) : _assetBundle = assetBundle ?? rootBundle;

  static const String defaultAssetPath =
      'assets/data/bible_reading_schedule.json';

  final AssetBundle _assetBundle;
  final String assetPath;

  ReadingPlan? _cachedPlan;

  @override
  Future<ReadingPlan> loadPlan() async {
    if (_cachedPlan != null) {
      return _cachedPlan!;
    }
    final rawJson = await _assetBundle.loadString(assetPath);
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException(
        'Bible reading schedule root must be an object',
      );
    }
    final rootMap = <String, dynamic>{};
    for (final entry in decoded.entries) {
      if (entry.key is! String) {
        throw const FormatException(
          'Bible reading schedule root keys must be strings',
        );
      }
      rootMap[entry.key as String] = entry.value;
    }

    final model = ReadingPlanModel.fromJson(rootMap);
    final plan = model.toEntity();
    _validatePlan(plan);
    _cachedPlan = plan;
    return plan;
  }

  @override
  Future<ReadingAssignment?> getAssignmentById(String assignmentId) async {
    final plan = await loadPlan();
    return plan.assignmentById(assignmentId);
  }

  @override
  Future<ReadingAssignment?> getAssignmentByDay(int day) async {
    final plan = await loadPlan();
    return plan.assignmentByDay(day);
  }

  /// Validates schedule integrity: unique section/assignment IDs, contiguous day numbers, non-empty readings.
  void _validatePlan(ReadingPlan plan) {
    final seenSectionIds = <String>{};
    for (final section in plan.sections) {
      if (!seenSectionIds.add(section.id)) {
        throw FormatException('Duplicate section id: ${section.id}');
      }
    }

    final seenIds = <String>{};
    final seenDays = <int>{};
    for (final assignment in plan.allAssignments) {
      if (!seenIds.add(assignment.id)) {
        throw FormatException('Duplicate assignment id: ${assignment.id}');
      }
      if (!seenDays.add(assignment.day)) {
        throw FormatException('Duplicate assignment day: ${assignment.day}');
      }
      if (assignment.readings.isEmpty) {
        throw FormatException('Assignment ${assignment.id} has no readings');
      }
    }

    for (var day = 1; day <= plan.allAssignments.length; day++) {
      if (!seenDays.contains(day)) {
        throw FormatException('Missing assignment day: $day');
      }
    }
  }
}
