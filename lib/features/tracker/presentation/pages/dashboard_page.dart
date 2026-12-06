import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/theme_controller.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../shared/widgets/theme_toggle_button.dart';
import '../../domain/tracker_models.dart';
import '../tracker_controller.dart';
import '../widgets/weekly_activity_chart.dart';

/// Minimalist Daily Tracker Dashboard Page.
class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.controller,
    required this.themeController,
  });

  final TrackerController controller;
  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([controller, themeController]),
      builder: (context, _) {
        final palette = context.palette;
        final now = DateTime.now();
        final sessions = controller.sessions;
        final streak = controller.currentStreak;
        final buckets = controller.last7Days;

        return SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dashboard',
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Daily focus overview',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          ThemeToggleButton(
                            isDark: themeController.isDark,
                            onToggle: themeController.toggleTheme,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Daily Goal Progress Card
                      _DailyGoalCard(
                        todayTotal: controller.todayTotal,
                        dailyGoal: controller.dailyGoal,
                        progress: controller.dailyGoalProgress,
                        onEditGoal: () => _showGoalSheet(context),
                      ),

                      const SizedBox(height: 14),

                      // Key Metrics Row
                      Row(
                        children: [
                          Expanded(
                            child: _MetricCard(
                              label: 'Streak',
                              value: '$streak ${streak == 1 ? 'day' : 'days'}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MetricCard(
                              label: '7-Day Total',
                              value: DurationFormatter.compact(
                                  controller.weeklyTotal),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MetricCard(
                              label: 'Daily Avg',
                              value: DurationFormatter.compact(
                                  controller.dailyAverage),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // 7-Day Monochrome Bar Chart
                      WeeklyActivityChart(buckets: buckets),

                      const SizedBox(height: 28),

                      // Session History Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Recent Sessions',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${sessions.length} total',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: palette.textMuted),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),

              if (sessions.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 116),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 36,
                        horizontal: 24,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.hourglass,
                            size: 28,
                            color: palette.textMuted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No focus sessions yet',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Slide to start on Home to log your first session.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 116),
                  sliver: SliverList.separated(
                    itemCount: sessions.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final session = sessions[index];
                      return _SessionTile(
                        session: session,
                        now: now,
                        onDismissed: () => _deleteWithUndo(context, session),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _deleteWithUndo(BuildContext context, StudySession session) {
    final palette = context.palette;
    controller.deleteSession(session.id);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: palette.accent,
          content: Text(
            'Removed "${session.title}"',
            style: TextStyle(color: palette.onAccent, fontSize: 13),
          ),
          action: SnackBarAction(
            label: 'Undo',
            textColor: palette.onAccent,
            onPressed: () => controller.restoreSession(session),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 92),
        ),
      );
  }

  void _showGoalSheet(BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _DailyGoalSheet(
          initialMinutes: controller.dailyGoalMinutes,
          onSave: (minutes) => controller.setDailyGoalMinutes(minutes),
        );
      },
    );
  }
}

class _DailyGoalCard extends StatelessWidget {
  const _DailyGoalCard({
    required this.todayTotal,
    required this.dailyGoal,
    required this.progress,
    required this.onEditGoal,
  });

  final Duration todayTotal;
  final Duration dailyGoal;
  final double progress;
  final VoidCallback onEditGoal;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final percent = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Today\'s Goal',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              GestureDetector(
                onTap: onEditGoal,
                child: Text(
                  'Edit',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                DurationFormatter.compact(todayTotal),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '/ ${DurationFormatter.compact(dailyGoal)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: palette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              Text(
                '$percent%',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 6,
              width: double.infinity,
              color: palette.trackInactive,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress.clamp(0.0, 1.0),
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
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.session,
    required this.now,
    required this.onDismissed,
  });

  final StudySession session;
  final DateTime now;
  final VoidCallback onDismissed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Dismissible(
      key: ValueKey(session.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismissed(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: palette.destructive.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          LucideIcons.trash2,
          color: palette.destructive,
          size: 20,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border, width: 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${DurationFormatter.dayLabel(session.startedAt.toLocal(), now)} · ${DurationFormatter.timeOfDay(session.startedAt)} – ${DurationFormatter.timeOfDay(session.endedAt)}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              DurationFormatter.compact(session.duration),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyGoalSheet extends StatefulWidget {
  const _DailyGoalSheet({
    required this.initialMinutes,
    required this.onSave,
  });

  final int initialMinutes;
  final ValueChanged<int> onSave;

  @override
  State<_DailyGoalSheet> createState() => _DailyGoalSheetState();
}

class _DailyGoalSheetState extends State<_DailyGoalSheet> {
  late int _minutes;

  @override
  void initState() {
    super.initState();
    _minutes = widget.initialMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily Focus Goal',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            DurationFormatter.compact(Duration(minutes: _minutes)),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 16),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: palette.accent,
              inactiveTrackColor: palette.trackInactive,
              thumbColor: palette.accent,
              overlayColor: palette.accent.withValues(alpha: 0.12),
            ),
            child: Slider(
              min: 30,
              max: 480,
              divisions: 30,
              value: _minutes.toDouble().clamp(30, 480),
              onChanged: (value) {
                setState(() => _minutes = (value / 15).round() * 15);
              },
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                widget.onSave(_minutes);
                Navigator.of(context).pop();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Center(
                  child: Text(
                    'Save Goal',
                    style: TextStyle(
                      color: palette.onAccent,
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
