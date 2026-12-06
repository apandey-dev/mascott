import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../shared/widgets/theme_toggle_button.dart';
import '../tracker_controller.dart';
import '../widgets/focus_companion_widget.dart';
import '../widgets/focus_session_rect_card.dart';
import '../widgets/slide_to_start_pill.dart';

/// Minimalist Focus Timer Home Page.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.themeController,
  });

  final TrackerController controller;
  final ThemeController themeController;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  TrackerController get controller => widget.controller;
  ThemeController get themeController => widget.themeController;

  Future<void> _ensurePermissions() async {
    final bridge = controller.liveBridge;
    if (bridge == null) return;

    final hasNotif = await bridge.hasNotificationPermission();
    if (!hasNotif) {
      await bridge.requestNotificationPermission();
    }
  }

  Future<void> _openWhatAreYouDoingSheet(BuildContext context) async {
    final title = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _WhatAreYouDoingSheet(),
    );

    if (title == null) return;
    await _ensurePermissions();
    await controller.startSession(title: title);
  }

  Future<void> _handlePause() async {
    HapticFeedback.lightImpact();
    await controller.pauseSession();
  }

  Future<void> _handleResume() async {
    HapticFeedback.mediumImpact();
    await controller.resumeSession();
  }

  Future<void> _handleStopAndSave(BuildContext context) async {
    HapticFeedback.heavyImpact();
    final saved = await controller.stopAndSaveSession();

    if (!context.mounted) return;
    if (saved != null) {
      _showFeedback(
        context,
        'Saved ${DurationFormatter.compact(saved.duration)} · ${saved.title}',
      );
    } else {
      _showFeedback(context, 'Session under 1 second was not saved');
    }
  }

  void _showFeedback(BuildContext context, String message) {
    final palette = context.palette;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: palette.accent,
          content: Text(
            message,
            style: TextStyle(color: palette.onAccent, fontSize: 13),
          ),
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 92),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, themeController]),
      builder: (context, _) {
        final now = DateTime.now();
        final isSessionActive = controller.isActive;

        return SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    16,
                    24,
                    isSessionActive ? 28 : 92,
                  ),
                  child: Column(
                    children: [
                      // Top Header Row: stays identical in idle & active states
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Arpit Pandey',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  DurationFormatter.fullWeekdayAndDate(now),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          ThemeToggleButton(
                            isDark: themeController.isDark,
                            onToggle: themeController.toggleTheme,
                            onSelectDark: (dark) =>
                                themeController.setThemeMode(
                              dark ? ThemeMode.dark : ThemeMode.light,
                            ),
                          ),
                        ],
                      ),

                      if (!isSessionActive) ...[
                        const SizedBox(height: 24),
                        _TodaySummaryBox(
                          todayTotal: controller.todayTotal,
                          dailyGoal: controller.dailyGoal,
                          goalProgress: controller.dailyGoalProgress,
                          sessionCount: controller.todaySessionCount,
                          streak: controller.currentStreak,
                        ),
                        const Spacer(),
                        const FocusCompanionWidget(),
                        const Spacer(),
                        SlideToStartPill(
                          onSlideComplete: () =>
                              _openWhatAreYouDoingSheet(context),
                        ),
                      ] else ...[
                        const Spacer(),
                        const FocusCompanionWidget(compact: true),
                        const SizedBox(height: 12),
                        FocusSessionRectCard(
                          title: controller.currentTitle,
                          elapsed: controller.elapsed,
                          isRunning: controller.isRunning,
                          isPaused: controller.isPaused,
                          goalProgress: controller.dailyGoalProgress,
                        ),
                        const Spacer(),
                        _buildActiveControls(context),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActiveControls(BuildContext context) {
    return Row(
      key: ValueKey('active_${controller.isPaused}'),
      children: [
        Expanded(
          child: _PillActionButton(
            label: controller.isPaused ? 'Resume' : 'Pause',
            icon: controller.isPaused
                ? LucideIcons.play
                : LucideIcons.pause,
            isPrimary: controller.isPaused,
            onTap: controller.isPaused ? _handleResume : _handlePause,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _PillActionButton(
            label: 'Finish',
            icon: LucideIcons.square,
            isPrimary: !controller.isPaused,
            onTap: () => _handleStopAndSave(context),
          ),
        ),
      ],
    );
  }
}

class _TodaySummaryBox extends StatelessWidget {
  const _TodaySummaryBox({
    required this.todayTotal,
    required this.dailyGoal,
    required this.goalProgress,
    required this.sessionCount,
    required this.streak,
  });

  final Duration todayTotal;
  final Duration dailyGoal;
  final double goalProgress;
  final int sessionCount;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final percent = (goalProgress * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Today\'s Focus',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$percent% of goal',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                DurationFormatter.compact(todayTotal),
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 40,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '/ ${DurationFormatter.compact(dailyGoal)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 6,
              width: double.infinity,
              color: palette.trackInactive,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: goalProgress.clamp(0.0, 1.0),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            height: 1,
            width: double.infinity,
            color: palette.border,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sessions Today',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$sessionCount ${sessionCount == 1 ? 'session' : 'sessions'}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 1,
                height: 36,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: palette.border,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Streak',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$streak ${streak == 1 ? 'day' : 'days'}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WhatAreYouDoingSheet extends StatefulWidget {
  const _WhatAreYouDoingSheet();

  @override
  State<_WhatAreYouDoingSheet> createState() => _WhatAreYouDoingSheetState();
}

class _WhatAreYouDoingSheetState extends State<_WhatAreYouDoingSheet> {
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _submit() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(_textController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: palette.border, width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'What are you doing?',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: 22,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Give this focus session a short name.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _textController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              maxLength: 40,
              onSubmitted: (_) => _submit(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: palette.textPrimary,
                  ),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'e.g. Deep work, Reading, Coding...',
                hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: palette.textMuted,
                    ),
                filled: true,
                fillColor: palette.surfaceElevated,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: palette.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: palette.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: palette.accent, width: 1.2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(null),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: palette.surfaceElevated,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: palette.border),
                      ),
                      child: Center(
                        child: Text(
                          'Cancel',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: _submit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          'Start Session',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: palette.onAccent),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PillActionButton extends StatefulWidget {
  const _PillActionButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  @override
  State<_PillActionButton> createState() => _PillActionButtonState();
}

class _PillActionButtonState extends State<_PillActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 120),
        scale: _pressed ? 0.96 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: widget.isPrimary ? palette.accent : palette.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: widget.isPrimary ? palette.accent : palette.border,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                size: 20,
                color: widget.isPrimary
                    ? palette.onAccent
                    : palette.textPrimary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        color: widget.isPrimary
                            ? palette.onAccent
                            : palette.textPrimary,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
