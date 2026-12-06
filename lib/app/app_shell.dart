import 'package:material_ui/material_ui.dart';

import '../core/theme/theme_controller.dart';
import '../features/tracker/presentation/pages/dashboard_page.dart';
import '../features/tracker/presentation/pages/home_page.dart';
import '../features/tracker/presentation/tracker_controller.dart';
import '../shared/widgets/floating_segmented_nav_bar.dart';

/// Root navigation shell hosting Home and Dashboard with a bottom-center
/// floating segmented pill navbar that hides during active focus sessions.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.trackerController,
    required this.themeController,
  });

  final TrackerController trackerController;
  final ThemeController themeController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.trackerController,
      builder: (context, _) {
        final isSessionActive = widget.trackerController.isActive;
        final activeIndex = isSessionActive ? 0 : _currentIndex;

        return Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              _FadeScaleTabView(
                index: activeIndex,
                children: [
                  HomePage(
                    controller: widget.trackerController,
                    themeController: widget.themeController,
                  ),
                  DashboardPage(
                    controller: widget.trackerController,
                    themeController: widget.themeController,
                  ),
                ],
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: IgnorePointer(
                      ignoring: isSessionActive,
                      child: AnimatedSlide(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        offset: isSessionActive
                            ? const Offset(0, 1.5)
                            : Offset.zero,
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 220),
                          opacity: isSessionActive ? 0.0 : 1.0,
                          child: FloatingSegmentedNavBar(
                            currentIndex: activeIndex,
                            onChanged: (index) {
                              setState(() => _currentIndex = index);
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Preserves tab state while animating transitions smoothly between pages.
class _FadeScaleTabView extends StatelessWidget {
  const _FadeScaleTabView({
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: List.generate(children.length, (i) {
        final active = i == index;
        return IgnorePointer(
          ignoring: !active,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            opacity: active ? 1.0 : 0.0,
            child: AnimatedScale(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              scale: active ? 1.0 : 0.985,
              child: children[i],
            ),
          ),
        );
      }),
    );
  }
}
