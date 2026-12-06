import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_shell.dart';
import 'core/services/live_focus_bridge.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/tracker/data/tracker_repository.dart';
import 'features/tracker/presentation/tracker_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  final themeController = ThemeController(prefs: prefs);
  final repository = TrackerRepository(prefs: prefs);
  final liveBridge = LiveFocusBridge();
  final trackerController = TrackerController(
    repository: repository,
    liveBridge: liveBridge,
    isDarkProvider: () => themeController.isDark,
  );

  runApp(
    FocusTrackerApp(
      themeController: themeController,
      trackerController: trackerController,
    ),
  );
}

class FocusTrackerApp extends StatelessWidget {
  const FocusTrackerApp({
    super.key,
    required this.themeController,
    required this.trackerController,
  });

  final ThemeController themeController;
  final TrackerController trackerController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          title: 'Mascott',
          debugShowCheckedModeBanner: false,
          themeMode: themeController.themeMode,
          theme: AppTheme.build(Brightness.light),
          darkTheme: AppTheme.build(Brightness.dark),
          themeAnimationDuration: const Duration(milliseconds: 280),
          themeAnimationCurve: Curves.easeOutCubic,
          home: AppShell(
            trackerController: trackerController,
            themeController: themeController,
          ),
        );
      },
    );
  }
}
