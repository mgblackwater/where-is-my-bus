import 'dart:async';

import 'package:intl/intl.dart';

import '../core/alert_rules.dart';
import '../core/constants.dart';
import '../models/bus_arrival.dart';
import 'live_activity_bridge.dart';
import 'reminder_scheduler.dart';

class _Alert {
  final AlertRequest request;
  String? activityId;
  ArrivalInfo? next;
  DateTime? lastOk;
  bool notifiedNow = false;

  _Alert(this.request);

  /// A stable notification id for this alert.
  int get notificationId => request.id.hashCode & 0x7fffffff;
}

/// Arrival alerts: a Live Activity countdown (iOS) and a reminder
/// notification at ETA − threshold, re-scheduled after every fetch.
/// At most [kMaxAlerts] at once. No location is used.
class ArrivalAlertService {
  final LiveActivityBridge _activities;
  final ReminderScheduler _reminders;
  final DateTime Function() _now;

  /// Fetches arrivals for one stop and service (the LTA call). When given,
  /// the service refreshes every [kAlertForegroundPoll] while alerts run.
  final Future<List<BusArrival>> Function(String stop, String service)? _fetch;

  final Map<String, _Alert> _alerts = {};
  final StreamController<List<AlertRequest>> _active =
      StreamController.broadcast();
  Timer? _poll;

  /// Why the last [start] returned false, in plain words.
  String? lastError;

  ArrivalAlertService({
    required LiveActivityBridge activities,
    required ReminderScheduler reminders,
    DateTime Function()? now,
    Future<List<BusArrival>> Function(String stop, String service)? fetch,
  }) : _activities = activities,
       _reminders = reminders,
       _now = now ?? DateTime.now,
       _fetch = fetch;

  Stream<List<AlertRequest>> get active => _active.stream;
  List<AlertRequest> get current => [for (final a in _alerts.values) a.request];

  Stream<String> get reminderTaps => _reminders.taps;

  void _changed() {
    _active.add(current);
    if (_alerts.isEmpty) {
      _poll?.cancel();
      _poll = null;
    } else if (_fetch != null && _poll == null) {
      _poll = Timer.periodic(kAlertForegroundPoll, (_) => refreshAll());
    }
  }

  Future<bool> start(AlertRequest r) async {
    lastError = null;
    // The same bus again replaces the old alert (e.g. a new threshold).
    for (final a in _alerts.values.toList()) {
      if (a.request.sameBus(r)) await stop(a.request.id);
    }
    if (_alerts.length >= kMaxAlerts) {
      lastError =
          'You can have at most $kMaxAlerts alerts at once. '
          'Stop one first.';
      return false;
    }
    if (!await _reminders.requestPermission()) {
      lastError =
          'Turn on notifications for Where Is My Bus SG in Settings '
          'to get arrival reminders.';
      return false;
    }
    final alert = _Alert(r);
    final now = _now();
    if (await _activities.areEnabled()) {
      try {
        alert.activityId = await _activities.start(
          r.id,
          _data(alert, now),
          staleDate: AlertRules.staleDate(now),
        );
      } catch (_) {
        // The reminder still works without the Live Activity.
      }
    }
    _alerts[r.id] = alert;
    _changed();
    return true;
  }

  Future<void> onFetch(String id, List<BusArrival> data, DateTime now) async {
    final alert = _alerts[id];
    if (alert == null) return;
    final r = alert.request;
    final match = data.where((a) => a.serviceNo == r.serviceNo);
    alert.next = match.isEmpty ? null : match.first.nextBus;
    alert.lastOk = now;

    final phase = AlertRules.phase(r, alert.next, now: now, lastOk: now);
    if (phase == AlertPhase.expired) {
      await stop(id);
      return;
    }

    final activityId = alert.activityId;
    if (activityId != null) {
      try {
        await _activities.update(
          activityId,
          _data(alert, now),
          staleDate: AlertRules.staleDate(now),
        );
      } catch (_) {}
    }

    await _reminders.cancel(alert.notificationId);
    final next = alert.next;
    if (next == null) return;
    final at = AlertRules.reminderAt(r, next, now: now);
    final body = AlertRules.reminderText(r, next, now);
    final payload = 'whereismybus://stop/${r.busStopCode}';
    if (at != null) {
      await _reminders.schedule(
        alert.notificationId,
        at,
        title: 'Bus ${r.serviceNo}',
        body: body,
        payload: payload,
      );
    } else if (AlertRules.notifyNow(r, next, now: now) && !alert.notifiedNow) {
      alert.notifiedNow = true;
      await _reminders.showNow(
        alert.notificationId,
        title: 'Bus ${r.serviceNo}',
        body: body,
        payload: payload,
      );
    }
  }

  /// Ends alerts whose time is up (5 min after due, or 60 min).
  Future<void> tick(DateTime now) async {
    for (final a in _alerts.values.toList()) {
      if (!now.isBefore(AlertRules.endAt(a.request, a.next))) {
        await stop(a.request.id);
      }
    }
  }

  /// Fetches every alert's bus once (the 20 s timer and background time).
  Future<void> refreshAll() async {
    final fetch = _fetch;
    if (fetch == null) return;
    for (final a in _alerts.values.toList()) {
      try {
        final data = await fetch(a.request.busStopCode, a.request.serviceNo);
        await onFetch(a.request.id, data, _now());
      } catch (_) {
        // Keep the last state; the activity goes stale on its own.
      }
    }
    await tick(_now());
  }

  /// The notification's Stop button: end every alert.
  Future<void> stopAll() async {
    for (final id in _alerts.keys.toList()) {
      await stop(id);
    }
  }

  Future<void> stop(String id) async {
    final alert = _alerts.remove(id);
    if (alert == null) return;
    await _reminders.cancel(alert.notificationId);
    final activityId = alert.activityId;
    if (activityId != null) {
      try {
        await _activities.end(activityId);
      } catch (_) {}
    }
    _changed();
  }

  /// What the Live Activity draws (ios/Shared/BusActivityAttributes.swift).
  Map<String, dynamic> _data(_Alert a, DateTime fetchedAt) {
    final r = a.request;
    final next = a.next;
    return {
      'serviceNo': r.serviceNo,
      'title': r.title,
      'busStopCode': r.busStopCode,
      'hasBus': next != null,
      'etaMs': next?.estimatedArrival.millisecondsSinceEpoch ?? 0,
      'live': next?.isLive ?? false,
      'fetchedAtMs': fetchedAt.millisecondsSinceEpoch,
      'estimateFrom': DateFormat('HH:mm').format(fetchedAt),
      'thresholdMin': r.thresholdMin,
    };
  }

  void dispose() {
    _poll?.cancel();
    _active.close();
  }
}
