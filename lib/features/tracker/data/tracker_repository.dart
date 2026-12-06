import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/tracker_models.dart';

/// Persists study sessions, active timer snapshot, and daily goal locally.
class TrackerRepository {
  TrackerRepository({required this._prefs});

  static const _sessionsKey = 'study_sessions_v1';
  static const _activeTimerKey = 'active_timer_v1';
  static const _dailyGoalMinutesKey = 'daily_goal_minutes_v1';
  static const int defaultDailyGoalMinutes = 120;

  final SharedPreferences _prefs;

  List<StudySession> loadSessions() {
    final raw = _prefs.getString(_sessionsKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final sessions = decoded
          .map((item) => StudySession.fromJson(item as Map<String, dynamic>))
          .toList();
      sessions.sort((a, b) => b.startedAt.compareTo(a.startedAt));
      return sessions;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSessions(List<StudySession> sessions) async {
    final encoded = jsonEncode(sessions.map((s) => s.toJson()).toList());
    await _prefs.setString(_sessionsKey, encoded);
  }

  ActiveTimerState loadActiveTimer() {
    final raw = _prefs.getString(_activeTimerKey);
    if (raw == null || raw.isEmpty) return const ActiveTimerState.idle();

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return ActiveTimerState.fromJson(decoded);
    } catch (_) {
      return const ActiveTimerState.idle();
    }
  }

  Future<void> saveActiveTimer(ActiveTimerState state) async {
    if (!state.isActive) {
      await _prefs.remove(_activeTimerKey);
      return;
    }
    await _prefs.setString(_activeTimerKey, jsonEncode(state.toJson()));
  }

  int loadDailyGoalMinutes() {
    final value = _prefs.getInt(_dailyGoalMinutesKey);
    if (value == null || value < 15) return defaultDailyGoalMinutes;
    return value;
  }

  Future<void> saveDailyGoalMinutes(int minutes) async {
    await _prefs.setInt(_dailyGoalMinutesKey, minutes);
  }
}
