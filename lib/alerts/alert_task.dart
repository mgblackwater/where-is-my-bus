import 'package:flutter_foreground_task/flutter_foreground_task.dart';

/// The Android foreground task for bus alerts. It only keeps time: every
/// 20 s it tells the app to fetch, and it passes on the notification's
/// Stop button. The fetching and the rules (AlertRules) stay in the app,
/// shared with iOS.
class AlertTask {
  static const Duration tick = Duration(seconds: 20);
  static const String tickMessage = 'tick';
  static const String stopMessage = 'stop';
  static const String stopButton = 'stop';
  static const String openButton = 'open';
}

@pragma('vm:entry-point')
void alertTaskCallback() {
  FlutterForegroundTask.setTaskHandler(_AlertTaskHandler());
}

class _AlertTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {
    FlutterForegroundTask.sendDataToMain(AlertTask.tickMessage);
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}

  @override
  void onNotificationButtonPressed(String id) {
    if (id == AlertTask.stopButton) {
      FlutterForegroundTask.sendDataToMain(AlertTask.stopMessage);
    } else {
      FlutterForegroundTask.launchApp();
    }
  }

  @override
  void onNotificationPressed() => FlutterForegroundTask.launchApp();
}
