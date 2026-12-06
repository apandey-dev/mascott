import 'tracker_models.dart';

/// Pure business-logic calculator for daily totals, streaks, and weekly trends.
class TrackerStatsCalculator {
  const TrackerStatsCalculator._();

  static DateTime normalizeLocalDate(DateTime dt) {
    final local = dt.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  static List<StudySession> sessionsForDate(
    List<StudySession> sessions,
    DateTime localDate,
  ) {
    final target = DateTime(localDate.year, localDate.month, localDate.day);
    return sessions.where((s) => s.localDate == target).toList(growable: false);
  }

  static Duration totalDurationForDate(
    List<StudySession> sessions,
    DateTime localDate,
  ) {
    var totalMs = 0;
    final target = DateTime(localDate.year, localDate.month, localDate.day);
    for (final s in sessions) {
      if (s.localDate == target) {
        totalMs += s.durationMs;
      }
    }
    return Duration(milliseconds: totalMs);
  }

  /// Calculates consecutive study days ending today (or yesterday if today
  /// has no logged session yet, preserving active streaks throughout the day).
  static int currentStreak(List<StudySession> sessions, DateTime now) {
    if (sessions.isEmpty) return 0;

    final activeDates = <DateTime>{};
    for (final s in sessions) {
      if (s.durationMs > 0) {
        activeDates.add(s.localDate);
      }
    }
    if (activeDates.isEmpty) return 0;

    final today = normalizeLocalDate(now);
    var cursor = activeDates.contains(today)
        ? today
        : today.subtract(const Duration(days: 1));

    if (!activeDates.contains(cursor)) return 0;

    var streak = 0;
    while (activeDates.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Returns 7 daily buckets ending on [now]'s local date in chronological order.
  static List<DailyBucket> last7Days(
    List<StudySession> sessions,
    DateTime now,
  ) {
    final today = normalizeLocalDate(now);
    final buckets = <DailyBucket>[];

    for (var offset = 6; offset >= 0; offset--) {
      final date = today.subtract(Duration(days: offset));
      var totalMs = 0;
      var count = 0;
      for (final s in sessions) {
        if (s.localDate == date) {
          totalMs += s.durationMs;
          count++;
        }
      }
      buckets.add(
        DailyBucket(
          date: date,
          totalDuration: Duration(milliseconds: totalMs),
          sessionCount: count,
        ),
      );
    }

    return buckets;
  }

  static Duration weeklyTotal(List<DailyBucket> buckets) {
    var totalMs = 0;
    for (final b in buckets) {
      totalMs += b.totalDuration.inMilliseconds;
    }
    return Duration(milliseconds: totalMs);
  }

  static Duration dailyAverage(List<DailyBucket> buckets) {
    if (buckets.isEmpty) return Duration.zero;
    final total = weeklyTotal(buckets).inMilliseconds;
    return Duration(milliseconds: total ~/ buckets.length);
  }
}
