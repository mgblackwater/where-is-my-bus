import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:where_is_my_bus/core/alight_tracker.dart';
import 'package:where_is_my_bus/models/bus_route_stop.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/services/alight_alert_service.dart';
import 'package:where_is_my_bus/services/location_session.dart';

import 'arrival_alert_service_test.dart' show FakeActivities, FakeReminders;

class FakeSession implements LocationSession {
  bool allow = true;
  bool running = false;
  int starts = 0;
  StreamController<LatLng>? _c;

  void send(LatLng p) => _c!.add(p);

  @override
  Future<bool> requestWhileInUse() async => allow;

  @override
  Stream<LatLng> start() {
    starts++;
    running = true;
    _c = StreamController<LatLng>();
    return _c!.stream;
  }

  @override
  Future<void> stop() async {
    running = false;
    await _c?.close();
  }
}

class _Route {
  final List<BusRouteStop> route = [];
  final Map<String, BusStop> stops = {};
  final List<LatLng> track = [];
  late final String destination;

  _Route(String name) {
    final j =
        jsonDecode(File('test/fixtures/$name.json').readAsStringSync())
            as Map<String, dynamic>;
    destination = j['destinationCode'] as String;
    for (final r in (j['route'] as List).cast<Map<String, dynamic>>()) {
      route.add(
        BusRouteStop(
          serviceNo: '961',
          operator: 'SMRT',
          direction: 1,
          stopSequence: r['seq'] as int,
          busStopCode: r['code'] as String,
          distanceKm: 0,
          wdFirst: '-',
          wdLast: '-',
          satFirst: '-',
          satLast: '-',
          sunFirst: '-',
          sunLast: '-',
        ),
      );
      stops[r['code'] as String] = BusStop(
        busStopCode: r['code'] as String,
        description: r['name'] as String,
        latitude: (r['lat'] as num).toDouble(),
        longitude: (r['lng'] as num).toDouble(),
      );
    }
    for (final p in (j['track'] as List).cast<List>()) {
      track.add(LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()));
    }
  }
}

void main() {
  late FakeSession session;
  late FakeReminders reminders;
  late FakeActivities activities;
  late DateTime now;
  late _Route r;
  late int backgroundCalls;
  late int vibrations;

  AlightAlertService make() => AlightAlertService(
    session: session,
    reminders: reminders,
    activities: activities,
    routeOf: (svc, dir) => r.route,
    stopOf: (code) => r.stops[code],
    now: () => now,
    vibrate: () async => vibrations++,
    onBackgroundTime: () async => backgroundCalls++,
  );

  setUp(() {
    session = FakeSession();
    reminders = FakeReminders();
    activities = FakeActivities();
    now = DateTime(2026, 12, 4, 8);
    r = _Route('alight_straight');
    backgroundCalls = 0;
    vibrations = 0;
  });

  Future<void> ride(AlightAlertService s, Iterable<LatLng> points) async {
    for (final p in points) {
      session.send(p);
      await Future<void>.delayed(Duration.zero);
      now = now.add(const Duration(seconds: 15));
    }
  }

  test('permission denied returns false and explains', () async {
    session.allow = false;
    final s = make();
    expect(
      await s.start(
        serviceNo: '961',
        direction: 1,
        destinationCode: r.destination,
      ),
      isFalse,
    );
    expect(s.lastError, contains('location'));
    expect(session.starts, 0);
    s.dispose();
  });

  test('warns one stop before and at 300 m, then stops on arrival', () async {
    final s = make();
    expect(
      await s.start(
        serviceNo: '961',
        direction: 1,
        destinationCode: r.destination,
      ),
      isTrue,
    );
    expect(session.running, isTrue);
    expect(activities.live, hasLength(1));

    await ride(s, r.track);

    final texts = reminders.shownNow;
    expect(texts.where((t) => t.startsWith('Next stop: Stop 5')), hasLength(1));
    expect(texts.where((t) => t.contains('coming up')), hasLength(1));
    expect(texts.where((t) => t.startsWith("You're at Stop 5")), hasLength(1));
    expect(
      texts.indexWhere((t) => t.startsWith('Next stop')),
      lessThan(texts.indexWhere((t) => t.contains('coming up'))),
    );
    expect(vibrations, greaterThanOrEqualTo(3));

    // Stopped by itself: no location session, no activity, not running.
    expect(session.running, isFalse);
    expect(activities.live, isEmpty);
    expect(s.running, isFalse);
    s.dispose();
  });

  test('the Live Activity shows the stops left', () async {
    final s = make();
    await s.start(
      serviceNo: '961',
      direction: 1,
      destinationCode: r.destination,
    );
    await ride(s, r.track.take(1));
    expect(activities.live.values.single['alightText'], '4 stops to Stop 5');
    expect(activities.live.values.single['stopsLeft'], 4);
    s.dispose();
  });

  test('alight tracker stops on arrival and on timeout', () async {
    final s = make();
    await s.start(
      serviceNo: '961',
      direction: 1,
      destinationCode: r.destination,
    );
    await ride(s, r.track.take(2));
    now = now.add(const Duration(minutes: 90));
    await s.check();
    expect(session.running, isFalse);
    expect(s.running, isFalse);
    expect(reminders.shownNow.last, contains('90 minutes'));
    s.dispose();
  });

  test('lost location is said once, and a new fix clears it', () async {
    final s = make();
    await s.start(
      serviceNo: '961',
      direction: 1,
      destinationCode: r.destination,
    );
    await ride(s, r.track.take(1));
    now = now.add(const Duration(minutes: 3));
    await s.check();
    await s.check();
    expect(
      reminders.shownNow.where((t) => t.startsWith('Lost location')),
      hasLength(1),
    );
    expect(s.current!.phase, AlightPhase.lostFix);
    await ride(s, r.track.skip(1).take(1));
    expect(s.current!.phase, isNot(AlightPhase.lostFix));
    s.dispose();
  });

  test('Stop ends the session', () async {
    final s = make();
    await s.start(
      serviceNo: '961',
      direction: 1,
      destinationCode: r.destination,
    );
    await s.stop();
    expect(session.running, isFalse);
    expect(activities.live, isEmpty);
    expect(s.running, isFalse);
    s.dispose();
  });

  test(
    'background time is shared with arrival alerts about once a minute',
    () async {
      final s = make();
      await s.start(
        serviceNo: '961',
        direction: 1,
        destinationCode: r.destination,
      );
      await ride(s, r.track.take(9)); // 2 minutes of fixes
      expect(backgroundCalls, inInclusiveRange(2, 3));
      s.dispose();
    },
  );

  test('a route that is not loaded is refused', () async {
    r.route.clear();
    final s = make();
    expect(
      await s.start(serviceNo: '961', direction: 1, destinationCode: 'X'),
      isFalse,
    );
    expect(session.starts, 0);
    s.dispose();
  });
}
