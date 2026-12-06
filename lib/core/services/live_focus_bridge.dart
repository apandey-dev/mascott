import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Platform bridge for live running notifications and permission prompts.
class LiveFocusBridge {
  LiveFocusBridge() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static const MethodChannel _channel =
      MethodChannel('com.arpitpandey.mascott/focus_live');

  VoidCallback? _onPause;
  VoidCallback? _onResume;
  VoidCallback? _onFinish;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void registerActionHandlers({
    VoidCallback? onPause,
    VoidCallback? onResume,
    VoidCallback? onFinish,
  }) {
    _onPause = onPause;
    _onResume = onResume;
    _onFinish = onFinish;
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'onNotificationPause':
        _onPause?.call();
      case 'onNotificationResume':
        _onResume?.call();
      case 'onNotificationFinish':
        _onFinish?.call();
    }
  }

  Future<bool> hasNotificationPermission() async {
    if (!_isAndroid) return true;
    try {
      return await _channel.invokeMethod<bool>('hasNotificationPermission') ??
          true;
    } catch (_) {
      return true;
    }
  }

  Future<void> requestNotificationPermission() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('requestNotificationPermission');
    } catch (_) {}
  }

  Future<void> startOrUpdateLive({
    required String title,
    required bool isPaused,
    required Duration elapsed,
    required bool isDark,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('startOrUpdateLive', {
        'title': title,
        'isPaused': isPaused,
        'elapsedMs': elapsed.inMilliseconds,
        'isDark': isDark,
      });
    } catch (_) {}
  }

  Future<void> stopLive() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('stopLive');
    } catch (_) {}
  }
}
