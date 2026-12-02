import 'package:flutter/services.dart';

/// iOS background time for running alerts: a `BGAppRefreshTask`
/// (`sg.whereismybus.refresh`) registered in ios/Runner/NativeBridge.swift.
/// iOS decides if and when it runs; nothing depends on it running.
class BackgroundRefresh {
  static const MethodChannel _channel = MethodChannel('whereismybus/native');

  /// Runs [onRefresh] when iOS gives the app background time.
  void attach(Future<void> Function() onRefresh) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'backgroundRefresh') {
        await onRefresh();
        return true;
      }
      return null;
    });
  }

  /// Ask for background time only while an alert is running.
  Future<void> setEnabled(bool on) async {
    try {
      await _channel.invokeMethod(on ? 'scheduleRefresh' : 'cancelRefresh');
    } catch (_) {
      // Not on iOS, or not available: the foreground poll still works.
    }
  }
}
