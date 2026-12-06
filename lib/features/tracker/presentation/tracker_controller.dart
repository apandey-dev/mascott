import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/services/live_focus_bridge.dart';
import '../data/tracker_repository.dart';
import '../domain/tracker_models.dart';
import '../domain/tracker_stats_calculator.dart';

/// Lifecycle-aware, battery-optimized state controller for study tracking.
///
/// - Derives elapsed time from wall-clock timestamps rather than counting ticks.
/// - Suspends the UI ticker whenever the app moves to the background.
/// - Persists active session state so OS process kills never lose progress.
class TrackerController extends ChangeNotifier with WidgetsBindingObserver {
  TrackerController({
    required this._repository,
    DateTime Function()? clock,
    this._observeLifecycle = true,
    this._liveBridge,
    this._isDarkProvider,
  }) : _clock = clock ?? DateTime.now {
    _sessions = _repository.loadSessions();
    _timerState = _repository.loadActiveTimer();
    _dailyGoalMinutes = _repository.loadDailyGoalMinutes();
    _elapsed = _timerState.elapsedAt(_clock());

    _liveBridge?.registerActionHandlers(
      onPause: pauseSession,
      onResume: resumeSession,
      onFinish: stopAndSaveSession,
    );

    if (_observeLifecycle) {
      WidgetsBinding.instance.addObserver(this);
    }
    _syncTicker();
    if (_timerState.isActive) {
      _syncLiveNotification();
    }
  }

  final TrackerRepository _repository;
  final DateTime Function() _clock;
  final bool _observeLifecycle;
  final LiveFocusBridge? _liveBridge;
  final bool Function()? _isDarkProvider;

  LiveFocusBridge? get liveBridge => _liveBridge;

  Timer? _ticker;
  bool _isForeground = true;

  late ActiveTimerState _timerState;
  late List<StudySession> _sessions;
  late int _dailyGoalMinutes;
  Duration _elapsed = Duration.zero;

  ActiveTimerState get timerState => _timerState;
  bool get isRunning => _timerState.isActive && !_timerState.isPaused;
  bool get isPaused => _timerState.isActive && _timerState.isPaused;
  bool get isActive => _timerState.isActive;
  String get currentTitle => _timerState.title;
  Duration get elapsed => _elapsed;
  List<StudySession> get sessions => List.unmodifiable(_sessions);
  int get dailyGoalMinutes => _dailyGoalMinutes;
  Duration get dailyGoal => Duration(minutes: _dailyGoalMinutes);

  Duration get todayTotal =>
      TrackerStatsCalculator.totalDurationForDate(_sessions, _clock());

  int get todaySessionCount =>
      TrackerStatsCalculator.sessionsForDate(_sessions, _clock()).length;

  int get currentStreak =>
      TrackerStatsCalculator.currentStreak(_sessions, _clock());

  List<DailyBucket> get last7Days =>
      TrackerStatsCalculator.last7Days(_sessions, _clock());

  Duration get weeklyTotal => TrackerStatsCalculator.weeklyTotal(last7Days);

  Duration get dailyAverage => TrackerStatsCalculator.dailyAverage(last7Days);

  double get dailyGoalProgress {
    final goalMs = dailyGoal.inMilliseconds;
    if (goalMs <= 0) return 0;
    final totalMs = todayTotal.inMilliseconds + (isActive ? _elapsed.inMilliseconds : 0);
    return (totalMs / goalMs).clamp(0.0, 1.0);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _isForeground = true;
        _elapsed = _timerState.elapsedAt(_clock());
        _syncTicker();
        notifyListeners();
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        _isForeground = false;
        _stopTicker();
    }
  }

  Future<void> startSession({String title = ''}) async {
    if (_timerState.isActive) return;

    final nowMs = _clock().toUtc().millisecondsSinceEpoch;
    _timerState = ActiveTimerState(
      isActive: true,
      isPaused: false,
      startedAtMs: nowMs,
      accumulatedPausedMs: 0,
      pausedAtMs: null,
      title: title.trim(),
    );
    _elapsed = Duration.zero;
    _syncTicker();
    _syncLiveNotification();
    notifyListeners();
    await _repository.saveActiveTimer(_timerState);
  }

  Future<void> updateActiveTitle(String title) async {
    if (!_timerState.isActive) return;
    _timerState = _timerState.copyWith(title: title.trim());
    notifyListeners();
    await _repository.saveActiveTimer(_timerState);
  }

  Future<void> pauseSession() async {
    if (!isRunning) return;

    final now = _clock();
    _timerState = _timerState.copyWith(
      isPaused: true,
      pausedAtMs: now.toUtc().millisecondsSinceEpoch,
    );
    _elapsed = _timerState.elapsedAt(now);
    _syncTicker();
    _syncLiveNotification();
    notifyListeners();
    await _repository.saveActiveTimer(_timerState);
  }

  Future<void> resumeSession() async {
    if (!isPaused || _timerState.pausedAtMs == null) return;

    final now = _clock();
    final nowMs = now.toUtc().millisecondsSinceEpoch;
    final pauseDelta = nowMs - _timerState.pausedAtMs!;
    final updatedPausedMs =
        _timerState.accumulatedPausedMs + (pauseDelta > 0 ? pauseDelta : 0);

    _timerState = _timerState.copyWith(
      isPaused: false,
      accumulatedPausedMs: updatedPausedMs,
      clearPausedAt: true,
    );
    _elapsed = _timerState.elapsedAt(now);
    _syncTicker();
    _syncLiveNotification();
    notifyListeners();
    await _repository.saveActiveTimer(_timerState);
  }

  /// Stops the active session and saves it if duration >= 1 second.
  /// Returns the saved [StudySession] or `null` if discarded for being < 1s.
  Future<StudySession?> stopAndSaveSession({String? overrideTitle}) async {
    if (!_timerState.isActive || _timerState.startedAtMs == null) return null;

    final now = _clock();
    final activeDuration = _timerState.elapsedAt(now);
    final startedAt = DateTime.fromMillisecondsSinceEpoch(
      _timerState.startedAtMs!,
      isUtc: true,
    );
    final rawTitle = overrideTitle ?? _timerState.title;
    final cleanTitle =
        rawTitle.trim().isEmpty ? 'Focus Session' : rawTitle.trim();

    _timerState = const ActiveTimerState.idle();
    _elapsed = Duration.zero;
    _stopTicker();
    _stopLiveNotification();

    if (activeDuration.inSeconds < 1) {
      notifyListeners();
      await _repository.saveActiveTimer(_timerState);
      return null;
    }

    final session = StudySession(
      id: '${startedAt.millisecondsSinceEpoch}_${now.toUtc().millisecondsSinceEpoch}',
      title: cleanTitle,
      startedAt: startedAt,
      endedAt: now.toUtc(),
      durationMs: activeDuration.inMilliseconds,
    );

    _sessions = [session, ..._sessions];
    notifyListeners();
    await Future.wait([
      _repository.saveActiveTimer(_timerState),
      _repository.saveSessions(_sessions),
    ]);
    return session;
  }

  Future<void> discardSession() async {
    if (!_timerState.isActive) return;
    _timerState = const ActiveTimerState.idle();
    _elapsed = Duration.zero;
    _stopTicker();
    _stopLiveNotification();
    notifyListeners();
    await _repository.saveActiveTimer(_timerState);
  }

  Future<void> deleteSession(String id) async {
    _sessions = _sessions.where((s) => s.id != id).toList();
    notifyListeners();
    await _repository.saveSessions(_sessions);
  }

  Future<void> restoreSession(StudySession session) async {
    final updated = [session, ..._sessions]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _sessions = updated;
    notifyListeners();
    await _repository.saveSessions(_sessions);
  }

  Future<void> setDailyGoalMinutes(int minutes) async {
    final clamped = minutes.clamp(15, 720);
    _dailyGoalMinutes = clamped;
    notifyListeners();
    await _repository.saveDailyGoalMinutes(clamped);
  }

  void _syncTicker() {
    _stopTicker();
    if (_isForeground && isRunning) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        _elapsed = _timerState.elapsedAt(_clock());
        notifyListeners();
      });
    }
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _syncLiveNotification() {
    if (!_timerState.isActive) return;
    _liveBridge?.startOrUpdateLive(
      title:
          _timerState.title.isEmpty ? 'Focus Session' : _timerState.title,
      isPaused: _timerState.isPaused,
      elapsed: _elapsed,
      isDark: _isDarkProvider?.call() ?? false,
    );
  }

  void _stopLiveNotification() {
    _liveBridge?.stopLive();
  }

  @override
  void dispose() {
    _stopTicker();
    if (_observeLifecycle) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }
}
