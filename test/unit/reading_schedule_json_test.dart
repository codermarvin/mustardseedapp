import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mustard_seed/features/bible/domain/bible_resource_service.dart';
import 'package:mustard_seed/features/reading_plan/data/repositories/json_reading_plan_repository.dart';

class _FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = await File(key).readAsBytes();
    return ByteData.sublistView(bytes);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    return File(key).readAsString();
  }
}

void main() {
  group('Bundled Bible Reading Schedule JSON (SBR_E.pdf)', () {
    late JsonReadingPlanRepository repository;

    setUp(() {
      repository = JsonReadingPlanRepository(assetBundle: _FileAssetBundle());
    });

    test('loads, parses, and validates all 364 daily assignments', () async {
      final plan = await repository.loadPlan();

      expect(plan.planId, 'sbr_one_year');
      expect(plan.version, 1);
      expect(plan.sections.length, 11);
      expect(plan.totalAssignments, 364);

      // Contiguous days 1..364 and unique IDs
      final ids = <String>{};
      for (var day = 1; day <= 364; day++) {
        final assignment = plan.assignmentByDay(day);
        expect(assignment, isNotNull, reason: 'Missing day $day');
        expect(ids.add(assignment!.id), isTrue, reason: 'Duplicate ID');
        expect(assignment.readings, isNotEmpty);
        for (final r in assignment.readings) {
          expect(
            BibleResourceService.bookNumbers.containsKey(r.book),
            isTrue,
            reason: 'Unknown Bible book: ${r.book}',
          );
          expect(r.chapters, isNotEmpty);
          for (final ch in r.chapters) {
            expect(ch, greaterThan(0));
          }
        }
      }
    });

    test('covers all 66 Bible books and all 1,189 chapters', () async {
      final plan = await repository.loadPlan();
      final chaptersByBook = <String, Set<int>>{};

      for (final a in plan.allAssignments) {
        for (final r in a.readings) {
          chaptersByBook.putIfAbsent(r.book, () => <int>{}).addAll(r.chapters);
        }
      }

      expect(chaptersByBook.length, 66);
      final totalUniqueChapters = chaptersByBook.values.fold<int>(
        0,
        (sum, set) => sum + set.length,
      );
      expect(totalUniqueChapters, 1189);
    });

    test(
      'preserves multi-book assignments and Psalm 119 verse split',
      () async {
        final plan = await repository.loadPlan();

        final psalm119First = plan.allAssignments.firstWhere(
          (a) => a.readings.any((r) => r.displayRange == '116-119:63'),
        );
        final psalm119Second = plan.allAssignments.firstWhere(
          (a) => a.readings.any((r) => r.displayRange == '119:64-176'),
        );
        expect(psalm119Second.day, psalm119First.day + 1);

        final multiBookAssignments = plan.allAssignments
            .where((a) => a.readings.length > 1)
            .toList();
        expect(multiBookAssignments.length, 5);
        expect(
          multiBookAssignments.map((a) => a.displayTitle),
          containsAll([
            'Obadiah 1 & Jonah 1-4',
            'Nahum 1-3 & Habakkuk 1-3',
            'Zephaniah 1-3 & Haggai 1-2',
            'Titus 1-3 & Philemon 1',
            '2 John 1 & 3 John 1 & Jude 1',
          ]),
        );
      },
    );

    test(
      'preserves Red Diamond (historical) and Blue Dot (chronological) markers',
      () async {
        final plan = await repository.loadPlan();

        expect(plan.historicalOverviewAssignments.length, 106);
        expect(plan.chronologicalOverviewAssignments.length, 17);

        // Spot-check exact markers against SBR_E.pdf
        expect(plan.assignmentByDay(1)!.historicalOverview, isFalse); // Gen 1-3
        expect(
          plan.assignmentByDay(4)!.historicalOverview,
          isTrue,
        ); // Gen 12-15

        // Mark (6 assignments) + Acts (11 assignments) = 17 blue dots
        final chronoBooks = plan.chronologicalOverviewAssignments
            .map((a) => a.primaryBook)
            .toSet();
        expect(chronoBooks, {'Mark', 'Acts'});
      },
    );

    test(
      'supports next/previous and nextIncompleteAssignment navigation',
      () async {
        final plan = await repository.loadPlan();
        final day1 = plan.assignmentByDay(1)!;
        final day2 = plan.nextAssignment(day1.id);
        expect(day2?.day, 2);
        expect(plan.previousAssignment(day2!.id)?.id, day1.id);
        expect(plan.previousAssignment(day1.id), isNull);

        final nextIncomplete = plan.nextIncompleteAssignment({day1.id});
        expect(nextIncomplete?.id, day2.id);
      },
    );
  });
}
