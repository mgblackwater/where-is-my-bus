import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:where_is_my_bus/core/alight_tracker.dart';
import 'package:where_is_my_bus/models/bus_route_stop.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';

final _t0 = DateTime(2026, 12, 4, 8);

class _Fixture {
  final List<BusRouteStop> route;
  final List<BusStop> stops;
  final String destination;
  final List<LatLng> track;
  _Fixture(this.route, this.stops, this.destination, this.track);

  AlightTracker tracker() => AlightTracker(
    route: route,
    destinationCode: destination,
    stops: stops,
    startedAt: _t0,
  );
}

_Fixture _load(String name) {
  final j =
      jsonDecode(File('test/fixtures/$name.json').readAsStringSync())
          as Map<String, dynamic>;
  final route = <BusRouteStop>[];
  final stops = <BusStop>[];
  for (final r in (j['route'] as List).cast<Map<String, dynamic>>()) {
    route.add(
      BusRouteStop(
        serviceNo: '961',
        operator: 'SMRT',
        direction: 1,
        stopSequence: r['seq'] as int,
        busStopCode: r['code'] as String,
        distanceKm: 0,
        wdFirst: '0600',
        wdLast: '2330',
        satFirst: '0600',
        satLast: '2330',
        sunFirst: '0600',
        sunLast: '2330',
      ),
    );
    stops.add(
      BusStop(
        busStopCode: r['code'] as String,
        description: r['name'] as String,
        latitude: (r['lat'] as num).toDouble(),
        longitude: (r['lng'] as num).toDouble(),
      ),
    );
  }
  final track = [
    for (final p in (j['track'] as List).cast<List>())
      LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
  ];
  return _Fixture(route, stops, j['destinationCode'] as String, track);
}

/// Feeds the track one fix every 15 s.
List<AlightState> _ride(AlightTracker t, List<LatLng> track) => [
  for (final (i, p) in track.indexed)
    t.update(p, _t0.add(Duration(seconds: 15 * i))),
];

void main() {
  test('counts down stops along the route', () {
    final f = _load('alight_straight');
    final states = _ride(f.tracker(), f.track);
    expect(states.first.stopsLeft, 4);
    final left = states.map((s) => s.stopsLeft).toList();
    for (var i = 1; i < left.length; i++) {
      expect(left[i], lessThanOrEqualTo(left[i - 1]), reason: 'step $i');
    }
    expect(left, containsAll([4, 3, 2, 1, 0]));
    expect(states.first.destinationName, 'Stop 5');
  });

  test('warns one stop before', () {
    final f = _load('alight_straight');
    final states = _ride(f.tracker(), f.track);
    final firstWarn = states.indexWhere(
      (s) => s.phase == AlightPhase.oneStopBefore,
    );
    expect(firstWarn, isNonNegative);
    expect(states[firstWarn].stopsLeft, 1);
    expect(
      states.take(firstWarn).every((s) => s.phase == AlightPhase.riding),
      isTrue,
    );
  });

  test('arriving at 300 m', () {
    final f = _load('alight_straight');
    final states = _ride(f.tracker(), f.track);
    final arriving = states.firstWhere((s) => s.phase == AlightPhase.arriving);
    expect(arriving.distanceToDestinationM, lessThanOrEqualTo(300));
    expect(arriving.distanceToDestinationM, greaterThan(50));
    final arrived = states.firstWhere((s) => s.phase == AlightPhase.arrived);
    expect(arrived.distanceToDestinationM, lessThanOrEqualTo(50));
  });

  test('does not go backwards on a loop service', () {
    final f = _load('alight_loop');
    final t = f.tracker();
    final states = _ride(t, f.track);
    // On the way out, passing Blk 2 (33 m from Opp Blk 2) must not count
    // as being at the destination.
    final atBlk2 = t.copyForTest().update(const LatLng(1.3520, 103.7600), _t0);
    expect(atBlk2.stopsLeft, 4);
    expect(atBlk2.phase, AlightPhase.riding);

    final left = states.map((s) => s.stopsLeft).toList();
    for (var i = 1; i < left.length; i++) {
      expect(left[i], lessThanOrEqualTo(left[i - 1]), reason: 'step $i');
    }
    // Only on the way back does it arrive.
    final arrivedAt = states.indexWhere((s) => s.phase == AlightPhase.arrived);
    expect(arrivedAt, greaterThan(f.track.length ~/ 2));
    expect(states.first.stopsLeft, 5);
  });

  test('past the destination counts as arrived', () {
    final f = _load('alight_straight');
    final t = f.tracker();
    t.update(const LatLng(1.3530, 103.7495), _t0);
    // Jumped past stop 5 to stop 6 without a fix in between.
    final s = t.update(
      const LatLng(1.3590, 103.7495),
      _t0.add(const Duration(seconds: 30)),
    );
    expect(s.phase, AlightPhase.arrived);
  });

  test('lostFix after 2 min without updates', () {
    final f = _load('alight_straight');
    final t = f.tracker();
    t.update(f.track.first, _t0);
    expect(
      t.check(_t0.add(const Duration(minutes: 2))).phase,
      isNot(AlightPhase.lostFix),
    );
    expect(
      t.check(_t0.add(const Duration(minutes: 2, seconds: 1))).phase,
      AlightPhase.lostFix,
    );
    // A new fix clears it.
    expect(
      t.update(f.track[1], _t0.add(const Duration(minutes: 3))).phase,
      isNot(AlightPhase.lostFix),
    );
  });

  test('expires after 90 min', () {
    final f = _load('alight_straight');
    final t = f.tracker();
    t.update(f.track.first, _t0);
    expect(
      t.update(f.track[1], _t0.add(const Duration(minutes: 90))).phase,
      AlightPhase.expired,
    );
    expect(
      t.check(_t0.add(const Duration(minutes: 91))).phase,
      AlightPhase.expired,
    );
  });

  test('message texts', () {
    final f = _load('alight_straight');
    final s = f.tracker().update(f.track.first, _t0);
    expect(s.summary, '4 stops to Stop 5');
  });
}
