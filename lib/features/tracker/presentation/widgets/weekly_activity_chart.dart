import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../domain/tracker_models.dart';

/// Monochrome interactive 7-day bar chart with animated bar heights.
class WeeklyActivityChart extends StatefulWidget {
  const WeeklyActivityChart({
    super.key,
    required this.buckets,
  });

  final List<DailyBucket> buckets;

  @override
  State<WeeklyActivityChart> createState() => _WeeklyActivityChartState();
}

class _WeeklyActivityChartState extends State<WeeklyActivityChart> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final buckets = widget.buckets;
    final selectedIndex =
        (_selectedIndex != null && _selectedIndex! < buckets.length)
            ? _selectedIndex!
            : (buckets.isNotEmpty ? buckets.length - 1 : 0);

    final maxMinutes = buckets.fold<int>(
      60,
      (maxVal, b) => math.max(maxVal, b.totalDuration.inMinutes),
    );

    final selectedBucket =
        buckets.isNotEmpty ? buckets[selectedIndex] : null;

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
                '7-Day Activity',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (selectedBucket != null)
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    key: ValueKey('${selectedIndex}_${selectedBucket.totalDuration.inSeconds}'),
                    '${DurationFormatter.shortWeekday(selectedBucket.date)} · ${DurationFormatter.compact(selectedBucket.totalDuration)}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: palette.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 132,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(buckets.length, (index) {
                final bucket = buckets[index];
                final isSelected = index == selectedIndex;
                final ratio = maxMinutes == 0
                    ? 0.0
                    : (bucket.totalDuration.inMinutes / maxMinutes)
                        .clamp(0.0, 1.0);
                final barHeight = bucket.totalDuration.inSeconds == 0
                    ? 6.0
                    : math.max(12.0, ratio * 94.0);

                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedIndex = index);
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                          width: 18,
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? palette.accent
                                : bucket.totalDuration.inSeconds == 0
                                    ? palette.trackInactive
                                    : palette.textMuted.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          DurationFormatter.shortWeekday(bucket.date)
                              .substring(0, 1),
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: isSelected
                                    ? palette.textPrimary
                                    : palette.textMuted,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
