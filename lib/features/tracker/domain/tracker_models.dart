import 'package:flutter/foundation.dart';

/// A completed study / focus session recorded by the user.
@immutable
class StudySession {
  const StudySession({
    required this.id,
    required this.title,
    required this.startedAt,
    required this.endedAt,
    required this.durationMs,
  });

  final String id;
  final String title;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationMs;

  Duration get duration => Duration(milliseconds: durationMs);

  DateTime get localDate {
    final local = startedAt.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'endedAt': endedAt.toUtc().toIso8601String(),
        'durationMs': durationMs,
      };

  factory StudySession.fromJson(Map<String, dynamic> json) {
    return StudySession(
      id: json['id'] as String,
      title: (json['title'] as String?)?.trim().isNotEmpty == true
          ? json['title'] as String
          : 'Focus Session',
      startedAt: DateTime.parse(json['startedAt'] as String).toUtc(),
      endedAt: DateTime.parse(json['endedAt'] as String).toUtc(),
      durationMs: (json['durationMs'] as num).toInt(),
    );
  }
}

/// Persistent snapshot of an active or paused timer.
/// Elapsed time is always derived from wall-clock timestamps rather than
/// background tick counters, ensuring zero battery drain when backgrounded.
@immutable
class ActiveTimerState {
  const ActiveTimerState({
    required this.isActive,
    required this.isPaused,
    required this.startedAtMs,
    required this.accumulatedPausedMs,
    required this.pausedAtMs,
    required this.title,
  });

  const ActiveTimerState.idle()
      : isActive = false,
        isPaused = false,
        startedAtMs = null,
        accumulatedPausedMs = 0,
        pausedAtMs = null,
        title = '';

  final bool isActive;
  final bool isPaused;
  final int? startedAtMs;
  final int accumulatedPausedMs;
  final int? pausedAtMs;
  final String title;

  /// Computes exact active study duration at [now] without relying on timers.
  Duration elapsedAt(DateTime now) {
    if (!isActive || startedAtMs == null) return Duration.zero;
    final referenceMs =
        isPaused && pausedAtMs != null ? pausedAtMs! : now.toUtc().millisecondsSinceEpoch;
    final rawElapsedMs = referenceMs - startedAtMs! - accumulatedPausedMs;
    return Duration(milliseconds: rawElapsedMs < 0 ? 0 : rawElapsedMs);
  }

  ActiveTimerState copyWith({
    bool? isActive,
    bool? isPaused,
    int? startedAtMs,
    int? accumulatedPausedMs,
    int? pausedAtMs,
    bool clearPausedAt = false,
    String? title,
  }) {
    return ActiveTimerState(
      isActive: isActive ?? this.isActive,
      isPaused: isPaused ?? this.isPaused,
      startedAtMs: startedAtMs ?? this.startedAtMs,
      accumulatedPausedMs: accumulatedPausedMs ?? this.accumulatedPausedMs,
      pausedAtMs: clearPausedAt ? null : (pausedAtMs ?? this.pausedAtMs),
      title: title ?? this.title,
    );
  }

  Map<String, dynamic> toJson() => {
        'isActive': isActive,
        'isPaused': isPaused,
        'startedAtMs': startedAtMs,
        'accumulatedPausedMs': accumulatedPausedMs,
        'pausedAtMs': pausedAtMs,
        'title': title,
      };

  factory ActiveTimerState.fromJson(Map<String, dynamic> json) {
    return ActiveTimerState(
      isActive: json['isActive'] as bool? ?? false,
      isPaused: json['isPaused'] as bool? ?? false,
      startedAtMs: (json['startedAtMs'] as num?)?.toInt(),
      accumulatedPausedMs: (json['accumulatedPausedMs'] as num?)?.toInt() ?? 0,
      pausedAtMs: (json['pausedAtMs'] as num?)?.toInt(),
      title: json['title'] as String? ?? '',
    );
  }
}

@immutable
class DailyBucket {
  const DailyBucket({
    required this.date,
    required this.totalDuration,
    required this.sessionCount,
  });

  final DateTime date;
  final Duration totalDuration;
  final int sessionCount;
}
