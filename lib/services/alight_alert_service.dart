import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../core/alight_tracker.dart';
import '../core/constants.dart';
import '../models/bus_route_stop.dart';
import '../models/bus_stop.dart';
import 'live_activity_bridge.dart';
import 'location_session.dart';
import 'reminder_scheduler.dart';

/// The get-off alert (spec F10): a location session you start from a
/// visible screen, which warns one stop before your stop, again within
/// 300 m, and stops itself on arrival, after 90 min, or on Stop. Nothing
/// is recorded after the trip.
class AlightAlertService {
  static const int _notificationId = 900001;
  static const Duration _shareBackgroundEvery = Duration(minutes: 1);

  final LocationSession _session;
  final ReminderScheduler _reminders;
  final LiveActivityBridge? _activities;
  final List<BusRouteStop> Function(String serviceNo, int direction) _routeOf;
  final BusStop? Function(String code) _stopOf;
  final DateTime Function() _now;
  final Future<void> Function() _vibrate;
  final Future<void> Function()? _onBackgroundTime;

  final StreamController<AlightState?> _state = StreamController.broadcast();
  AlightTracker? _tracker;
  StreamSubscription<LatLng>? _positions;
  Timer? _checkTimer;
  String? _activityId;
  String _serviceNo = '';
  DateTime? _lastShared;
  bool _saidLost = false;

  AlightState? current;
  String? lastError;

  AlightAlertService({
    required LocationSession session,
    required ReminderScheduler reminders,
    LiveActivityBridge? activities,
    required List<BusRouteStop> Function(String serviceNo, int direction)
    routeOf,
    required BusStop? Function(String code) stopOf,
    DateTime Function()? now,
    Future<void> Function()? vibrate,
    Future<void> Function()? onBackgroundTime,
  }) : _session = session,
       _reminders = reminders,
       _activities = activities,
       _routeOf = routeOf,
       _stopOf = stopOf,
       _now = now ?? DateTime.now,
       _vibrate = vibrate ?? HapticFeedback.heavyImpact,
       _onBackgroundTime = onBackgroundTime;

  bool get running => _tracker != null;

  /// The state as it changes; null when the alert ends.
  Stream<AlightState?> get state => _state.stream;

  Future<bool> start({
    required String serviceNo,
    required int direction,
    required String destinationCode,
  }) async {
    lastError = null;
    if (running) await stop();
    final route = _routeOf(serviceNo, direction);
    if (route.isEmpty || !route.any((r) => r.busStopCode == destinationCode)) {
      lastError = 'This bus route is still loading. Try again in a moment.';
      return false;
    }
    if (!await _session.requestWhileInUse()) {
      lastError =
          'Allow location while using the app to get a get-off alert. '
          'It is only used during the trip.';
      return false;
    }
    if (!await _reminders.requestPermission()) {
      lastError =
          'Turn on notifications for Where Is My Bus SG in Settings to '
          'get a get-off alert.';
      return false;
    }

    final stops = [for (final r in route) ?_stopOf(r.busStopCode)];
    final started = _now();
    _tracker = AlightTracker(
      route: route,
      destinationCode: destinationCode,
      stops: stops,
      startedAt: started,
    );
    _serviceNo = serviceNo;
    _saidLost = false;
    _lastShared = started;
    current = null;

    final activities = _activities;
    if (activities != null && await activities.areEnabled()) {
      try {
        _activityId = await activities.start(
          'alight_$destinationCode',
          _data(null, destinationCode),
          staleDate: started.add(kLiveActivityStaleAfter),
        );
      } catch (_) {}
    }

    _positions = _session.start().listen(_onFix);
    _checkTimer = Timer.periodic(kAlightFixInterval, (_) => check());
    return true;
  }

  Future<void> _onFix(LatLng p) async {
    final tracker = _tracker;
    if (tracker == null) return;
    final now = _now();
    final before = current?.phase;
    final s = tracker.update(p, now);
    if (s.phase != AlightPhase.lostFix) _saidLost = false;
    await _apply(before, s, now);

    // Free background time: also refresh any arrival alert, about once a
    // minute (spec F5).
    final shared = _lastShared;
    if (_onBackgroundTime != null &&
        (shared == null || now.difference(shared) >= _shareBackgroundEvery)) {
      _lastShared = now;
      unawaited(_onBackgroundTime());
    }
  }

  /// Between fixes: lost location after 2 min, end after 90 min.
  Future<void> check() async {
    final tracker = _tracker;
    if (tracker == null) return;
    final before = current?.phase;
    await _apply(before, tracker.check(_now()), _now());
  }

  Future<void> _apply(AlightPhase? before, AlightState s, DateTime now) async {
    current = s;
    _state.add(s);
    if (s.phase != before) {
      switch (s.phase) {
        case AlightPhase.oneStopBefore:
          await _say('Next stop: ${s.destinationName}. Get ready to get off.');
        case AlightPhase.arriving:
          await _say(
            'Your stop ${s.destinationName} is coming up '
            '(about ${s.distanceToDestinationM.round()} m).',
          );
        case AlightPhase.arrived:
          await _say("You're at ${s.destinationName}.");
        case AlightPhase.lostFix:
          if (!_saidLost) {
            _saidLost = true;
            await _say('Lost location: watch for your stop.');
          }
        case AlightPhase.expired:
          await _say('Get-off alert ended after 90 minutes.');
        case AlightPhase.riding:
          break;
      }
    }
    final id = _activityId;
    if (id != null) {
      try {
        await _activities!.update(
          id,
          _data(s, null),
          staleDate: now.add(kLiveActivityStaleAfter),
        );
      } catch (_) {}
    }
    if (s.isOver) await stop();
  }

  Future<void> _say(String text) async {
    await _vibrate();
    await _reminders.showNow(
      _notificationId,
      title: 'Bus $_serviceNo',
      body: text,
      payload: 'whereismybus://home',
    );
  }

  Map<String, dynamic> _data(AlightState? s, String? destinationCode) => {
    'serviceNo': _serviceNo,
    'title': s == null ? 'Get-off alert' : 'Get off at ${s.destinationName}',
    'busStopCode': destinationCode ?? '',
    'hasBus': false,
    'etaMs': 0,
    'live': true,
    'estimateFrom': '',
    'alightText': s?.summary ?? 'Starting…',
    'stopsLeft': s?.stopsLeft ?? -1,
  };

  Future<void> stop() async {
    _checkTimer?.cancel();
    _checkTimer = null;
    await _positions?.cancel();
    _positions = null;
    await _session.stop();
    final id = _activityId;
    _activityId = null;
    if (id != null) {
      try {
        await _activities!.end(id);
      } catch (_) {}
    }
    // Nothing about the trip is kept.
    _tracker = null;
    current = null;
    _state.add(null);
  }

  void dispose() {
    _checkTimer?.cancel();
    _positions?.cancel();
    _state.close();
  }
}

/// The get-off alert service, when the app provides one (tests may not).
AlightAlertService? alightOf(BuildContext context) {
  try {
    return Provider.of<AlightAlertService>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}
