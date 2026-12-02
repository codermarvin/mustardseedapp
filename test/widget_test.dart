import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mustard_seed/app/app.dart';
import 'package:mustard_seed/core/database/hive_initializer.dart';
import 'package:mustard_seed/features/reading_plan/application/providers/app_providers.dart';
import 'package:mustard_seed/features/reading_plan/data/repositories/json_reading_plan_repository.dart';

class _InMemoryAssetBundle extends CachingAssetBundle {
  _InMemoryAssetBundle(this._scheduleJson);

  final String _scheduleJson;

  @override
  Future<ByteData> load(String key) async {
    final bytes = Uint8List.fromList(_scheduleJson.codeUnits);
    return ByteData.sublistView(bytes);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    return _scheduleJson;
  }
}

void main() {
  late Directory tempDir;
  late String scheduleJson;

  setUpAll(() {
    scheduleJson = File(
      'assets/data/bible_reading_schedule.json',
    ).readAsStringSync();
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mustard_seed_widget_');
    await HiveInitializer.init(testPath: tempDir.path);
  });

  tearDown(() async {
    await HiveInitializer.closeAll();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets(
    'Full MVP flow: onboarding -> garden -> complete reading -> tabs',
    (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            readingPlanRepositoryProvider.overrideWithValue(
              JsonReadingPlanRepository(
                assetBundle: _InMemoryAssetBundle(scheduleJson),
              ),
            ),
          ],
          child: const MustardSeedApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // 1. Onboarding screen appears on first launch
      expect(
        find.text('Start small. Grow steadily. Stay rooted.'),
        findsOneWidget,
      );
      expect(find.text('Plant Your Seed'), findsOneWidget);

      await tester.ensureVisible(find.text('Plant Your Seed'));
      await tester.pump();
      await tester.runAsync(() async {
        await tester.tap(find.text('Plant Your Seed'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // 2. Home Garden screen renders Mustard Seed and Day 1 reading
      expect(find.text('Mustard Seed'), findsWidgets);
      expect(find.text('Genesis 1-3'), findsOneWidget);

      // 3. Complete Day 1 reading
      await tester.ensureVisible(find.text('Mark Reading Completed'));
      await tester.pump();
      await tester.runAsync(() async {
        await tester.tap(find.text('Mark Reading Completed'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump(const Duration(milliseconds: 300));

      // Day 2 now becomes Today's reading and streak updates to 1 day
      expect(find.text('Genesis 4-7'), findsOneWidget);
      expect(find.text('1 day'), findsOneWidget);

      // 4. Navigate to Reading Plan tab
      await tester.tap(find.text('Plan'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Reading Plan'), findsOneWidget);
      expect(find.text('The Writings of Moses'), findsOneWidget);
      await tester.drag(find.text('Unfinished'), const Offset(-220, 0));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Historical ♦'), findsOneWidget);

      // 5. Navigate to Growth tab
      await tester.tap(find.text('Growth'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Growth & Milestones'), findsOneWidget);
      expect(find.text('Growth Timeline'), findsOneWidget);

      // 6. Navigate to Settings tab
      await tester.tap(find.text('Settings'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Daily Reminder'), findsOneWidget);
    },
  );
}
