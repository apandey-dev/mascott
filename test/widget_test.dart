import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mascott/core/theme/theme_controller.dart';
import 'package:mascott/core/utils/duration_formatter.dart';
import 'package:mascott/features/tracker/data/tracker_repository.dart';
import 'package:mascott/features/tracker/domain/tracker_models.dart';
import 'package:mascott/features/tracker/domain/tracker_stats_calculator.dart';
import 'package:mascott/features/tracker/presentation/tracker_controller.dart';
import 'package:mascott/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TrackerController & Background Timestamp Logic', () {
    test('calculates elapsed accurately across background pause/resume and pause states', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = TrackerRepository(prefs: prefs);

      var now = DateTime.utc(2026, 12, 6, 9, 0, 0);
      final controller = TrackerController(
        repository: repo,
        clock: () => now,
        observeLifecycle: false,
      );

      await controller.startSession(title: 'Algorithms');
      expect(controller.isRunning, isTrue);
      expect(controller.elapsed, Duration.zero);

      // Simulate app going to background for 25 minutes
      controller.didChangeAppLifecycleState(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 25));

      // On resume, elapsed jumps immediately to 25 minutes without background ticks
      controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(controller.elapsed, const Duration(minutes: 25));

      // Pause for 5 minutes
      await controller.pauseSession();
      expect(controller.isPaused, isTrue);
      now = now.add(const Duration(minutes: 5));
      expect(controller.elapsed, const Duration(minutes: 25));

      // Resume and study 10 more minutes -> total active = 35 minutes
      await controller.resumeSession();
      now = now.add(const Duration(minutes: 10));
      controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
      expect(controller.elapsed, const Duration(minutes: 35));

      final saved = await controller.stopAndSaveSession();
      expect(saved, isNotNull);
      expect(saved!.duration, const Duration(minutes: 35));
      expect(saved.title, 'Algorithms');
      expect(controller.sessions.length, 1);
      expect(controller.isActive, isFalse);

      controller.dispose();
    });

    test('restores active timer across simulated process kill', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      var now = DateTime.utc(2026, 12, 6, 10, 0, 0);
      final firstController = TrackerController(
        repository: TrackerRepository(prefs: prefs),
        clock: () => now,
        observeLifecycle: false,
      );
      await firstController.startSession(title: 'System Design');
      firstController.dispose();

      // App killed and reopened 40 minutes later
      now = now.add(const Duration(minutes: 40));
      final restoredController = TrackerController(
        repository: TrackerRepository(prefs: prefs),
        clock: () => now,
        observeLifecycle: false,
      );
      expect(restoredController.isRunning, isTrue);
      expect(restoredController.currentTitle, 'System Design');
      expect(restoredController.elapsed, const Duration(minutes: 40));
      restoredController.dispose();
    });
  });

  group('TrackerStatsCalculator & Formatting', () {
    test('computes streak and 7-day buckets accurately', () {
      final todayLocal = DateTime(2026, 12, 6, 12, 0);
      final sessions = [
        StudySession(
          id: '1',
          title: 'Day 1',
          startedAt: DateTime(2026, 12, 6, 8, 0).toUtc(),
          endedAt: DateTime(2026, 12, 6, 9, 0).toUtc(),
          durationMs: const Duration(hours: 1).inMilliseconds,
        ),
        StudySession(
          id: '2',
          title: 'Day 2',
          startedAt: DateTime(2026, 12, 5, 8, 0).toUtc(),
          endedAt: DateTime(2026, 12, 5, 8, 30).toUtc(),
          durationMs: const Duration(minutes: 30).inMilliseconds,
        ),
      ];

      expect(TrackerStatsCalculator.currentStreak(sessions, todayLocal), 2);
      final buckets = TrackerStatsCalculator.last7Days(sessions, todayLocal);
      expect(buckets.length, 7);
      expect(
        TrackerStatsCalculator.weeklyTotal(buckets),
        const Duration(hours: 1, minutes: 30),
      );
      expect(DurationFormatter.clock(const Duration(hours: 1, minutes: 5, seconds: 9)), '01:05:09');
    });
  });

  group('FocusTrackerApp Widget Tests', () {
    testWidgets('switches Day/Night theme, navigates between Home and Dashboard, and starts/stops timer', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final themeController = ThemeController(prefs: prefs);
      final trackerController = TrackerController(
        repository: TrackerRepository(prefs: prefs),
        observeLifecycle: false,
      );

      await tester.pumpWidget(
        FocusTrackerApp(
          themeController: themeController,
          trackerController: trackerController,
        ),
      );

      // Home screen visible
      expect(find.text('Arpit Pandey'), findsOneWidget);
      expect(find.text('Slide to start'), findsOneWidget);
      expect(find.text('READY'), findsNothing);

      // Day -> Night theme toggle
      expect(themeController.isDark, isFalse);
      await tester.tap(find.byIcon(LucideIcons.moon).first);
      await tester.pump(const Duration(milliseconds: 300));
      expect(themeController.isDark, isTrue);

      // Tap pixel neko companion -> reacts with "purr~"
      await tester.tap(find.byType(GestureDetector).at(2));
      await tester.pump(const Duration(milliseconds: 100));

      // Slide to start -> opens "What are you doing?" bottom sheet
      await tester.drag(find.byIcon(LucideIcons.arrowRight), const Offset(280, 0));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('What are you doing?'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Physics');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Start Session'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text('FOCUSING'), findsOneWidget);
      expect(find.text('Physics'), findsOneWidget);
      expect(find.text('Pause'), findsOneWidget);
      expect(find.text('Finish'), findsOneWidget);

      // Finish session so navbar returns, then navigate to Dashboard
      await tester.tap(find.text('Finish'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      // Navigate to Dashboard via floating pill icon
      await tester.tap(find.byIcon(LucideIcons.layoutDashboard));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('7-Day Activity'), findsOneWidget);

      trackerController.dispose();
    });
  });
}
