import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:intl/intl.dart';

import '../alerts/alert_task.dart';
import 'live_activity_bridge.dart';

/// Starts, updates and stops the Android foreground service, faked in tests.
abstract class ForegroundController {
  Future<void> start({required String title, required String text});
  Future<void> update({required String text});
  Future<void> stop();
}

/// The real controller: flutter_foreground_task, type dataSync (see
/// dev/store/play.md), stopped with the app (stopWithTask).
class FlutterForegroundController implements ForegroundController {
  static bool _initialised = false;

  static void _init() {
    if (_initialised) return;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'watching',
        channelName: 'Watching',
        channelDescription: 'The ongoing notification while a bus alert runs.',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(
          AlertTask.tick.inMilliseconds,
        ),
        allowWakeLock: true,
        stopWithTask: true,
      ),
    );
    _initialised = true;
  }

  @override
  Future<void> start({required String title, required String text}) async {
    _init();
    await FlutterForegroundTask.startService(
      serviceTypes: [ForegroundServiceTypes.dataSync],
      notificationTitle: title,
      notificationText: text,
      notificationButtons: const [
        NotificationButton(id: AlertTask.stopButton, text: 'Stop'),
        NotificationButton(id: AlertTask.openButton, text: 'Open'),
      ],
      callback: alertTaskCallback,
    );
  }

  @override
  Future<void> update({required String text}) =>
      FlutterForegroundTask.updateService(notificationText: text);

  @override
  Future<void> stop() => FlutterForegroundTask.stopService();
}

/// One line per alert, for the ongoing notification:
/// "Watching 961 at Bt Batok Int: 4 min, live · estimate from 08:12".
/// After 2 minutes without a successful fetch it says so.
String ongoingText(Map<String, dynamic> d, DateTime now) {
  final service = d['serviceNo'] as String? ?? '';
  final title = d['title'] as String? ?? '';
  final alight = d['alightText'] as String? ?? '';
  if (alight.isNotEmpty) return '$service: $alight';

  final fetchedAt = DateTime.fromMillisecondsSinceEpoch(
    (d['fetchedAtMs'] as num?)?.toInt() ?? now.millisecondsSinceEpoch,
  );
  final failing = now.difference(fetchedAt) > const Duration(minutes: 2);
  final from = DateFormat('HH:mm').format(fetchedAt);
  final source = failing
      ? "couldn't refresh since $from"
      : 'estimate from $from';

  final String time;
  if (d['hasBus'] != true) {
    time = 'no bus right now';
  } else {
    final eta = DateTime.fromMillisecondsSinceEpoch(
      (d['etaMs'] as num).toInt(),
    );
    final s = eta.difference(now).inSeconds;
    final m = s <= 0 ? 0 : (s + 1) ~/ 60;
    final when = m == 0 ? 'arriving' : '$m min';
    time = '$when, ${d['live'] == true ? 'live' : 'scheduled'}';
  }
  return 'Watching $service at $title: $time · $source';
}

/// The Android stand-in for a Live Activity: one ongoing foreground-service
/// notification listing every running alert, started with the first and
/// stopped with the last.
class AndroidOngoingBridge implements LiveActivityBridge {
  final ForegroundController _fg;
  final DateTime Function() _now;
  final Map<String, Map<String, dynamic>> _alerts = {};

  AndroidOngoingBridge(this._fg, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  String get _text =>
      [for (final d in _alerts.values) ongoingText(d, _now())].join('\n');

  @override
  Future<bool> areEnabled() async => true;

  @override
  Future<String?> start(
    String id,
    Map<String, dynamic> data, {
    required DateTime staleDate,
  }) async {
    final activityId = 'fg_$id';
    final first = _alerts.isEmpty;
    _alerts[activityId] = data;
    if (first) {
      await _fg.start(title: 'Bus alerts', text: _text);
    } else {
      await _fg.update(text: _text);
    }
    return activityId;
  }

  @override
  Future<void> update(
    String activityId,
    Map<String, dynamic> data, {
    required DateTime staleDate,
  }) async {
    if (!_alerts.containsKey(activityId)) return;
    _alerts[activityId] = {..._alerts[activityId]!, ...data};
    await _fg.update(text: _text);
  }

  @override
  Future<void> end(String activityId) async {
    if (_alerts.remove(activityId) == null) return;
    if (_alerts.isEmpty) {
      await _fg.stop();
    } else {
      await _fg.update(text: _text);
    }
  }

  /// Recount the minutes (on each 20 s tick).
  Future<void> refresh() async {
    if (_alerts.isNotEmpty) await _fg.update(text: _text);
  }
}
