import 'package:latlong2/latlong.dart';

import '../models/bus_route_stop.dart';
import '../models/bus_stop.dart';
import 'constants.dart';
import 'geo.dart';

enum AlightPhase { riding, oneStopBefore, arriving, arrived, lostFix, expired }

class AlightState {
  final AlightPhase phase;
  final int stopsLeft;
  final double distanceToDestinationM;
  final String destinationName;

  const AlightState({
    required this.phase,
    required this.stopsLeft,
    required this.distanceToDestinationM,
    required this.destinationName,
  });

  AlightState withPhase(AlightPhase p) => AlightState(
    phase: p,
    stopsLeft: stopsLeft,
    distanceToDestinationM: distanceToDestinationM,
    destinationName: destinationName,
  );

  bool get isOver =>
      phase == AlightPhase.arrived || phase == AlightPhase.expired;

  /// "3 stops to Bt Batok Ctrl" (for the Live Activity and Home).
  String get summary => switch (phase) {
    AlightPhase.arrived => 'At $destinationName',
    AlightPhase.lostFix => 'Lost location: watch for your stop.',
    _ when stopsLeft == 1 => '1 stop to $destinationName',
    _ => '$stopsLeft stops to $destinationName',
  };
}

/// Follows a bus ride stop by stop for the get-off alert (spec F10).
///
/// Each fix is matched to the nearest route stop **at or after** the last
/// match, looking only a few stops ahead, so it never goes backwards and a
/// loop service's other side of the road never counts. Warnings come in
/// order: one stop before, then within 300 m (on a later fix), then
/// arrived (within 50 m, or past the stop) at once.
class AlightTracker {
  /// How many stops ahead a single fix may move the match.
  static const int lookAhead = 4;

  final List<BusRouteStop> _route;
  final List<LatLng?> _points;
  final String _destinationCode;
  final String _destinationName;
  final DateTime startedAt;
  final List<BusStop> _stops;

  int _matched = -1;
  int _destIdx = -1;
  DateTime? _lastFixAt;
  AlightState? _last;

  AlightTracker({
    required List<BusRouteStop> route,
    required String destinationCode,
    required List<BusStop> stops,
    required this.startedAt,
  }) : _route = ([...route]
         ..sort((a, b) => a.stopSequence.compareTo(b.stopSequence))),
       _destinationCode = destinationCode,
       _stops = stops,
       _points = [],
       _destinationName = stops
           .where((s) => s.busStopCode == destinationCode)
           .map((s) => s.description)
           .firstWhere((_) => true, orElse: () => destinationCode) {
    final byCode = {for (final s in stops) s.busStopCode: s};
    for (final r in _route) {
      final s = byCode[r.busStopCode];
      _points.add(s == null ? null : LatLng(s.latitude, s.longitude));
    }
  }

  /// A fresh tracker with the same route and destination.
  AlightTracker copyForTest() => AlightTracker(
    route: _route,
    destinationCode: _destinationCode,
    stops: _stops,
    startedAt: startedAt,
  );

  double _dist(LatLng a, LatLng b) =>
      distanceMeters(a.latitude, a.longitude, b.latitude, b.longitude);

  AlightState update(LatLng position, DateTime now) {
    _lastFixAt = now;
    final previous = _last?.phase;

    // Match: nearest stop in the window at or after the last match.
    final from = _matched < 0 ? 0 : _matched;
    final to = _matched < 0
        ? _points.length - 1
        : (_matched + lookAhead).clamp(0, _points.length - 1);
    var best = from;
    var bestD = double.infinity;
    for (var i = from; i <= to; i++) {
      final p = _points[i];
      if (p == null) continue;
      final d = _dist(position, p);
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    _matched = best;

    if (_destIdx < 0) {
      // The destination after where the ride starts (loops repeat codes).
      _destIdx = _route.indexWhere(
        (r) => r.busStopCode == _destinationCode,
        best,
      );
      if (_destIdx < 0) {
        _destIdx = _route.lastIndexWhere(
          (r) => r.busStopCode == _destinationCode,
        );
      }
    }

    final destPoint = _destIdx >= 0 ? _points[_destIdx] : null;
    final dist = destPoint == null
        ? double.infinity
        : _dist(position, destPoint);
    final stopsLeft = _destIdx < 0
        ? 0
        : (_destIdx - _matched).clamp(0, 1 << 30);

    AlightPhase phase;
    if (!now.isBefore(startedAt.add(kAlightMaxDuration))) {
      phase = AlightPhase.expired;
    } else if (previous == AlightPhase.arrived ||
        _matched > _destIdx ||
        (dist <= kAlightArrivedMetres && _matched >= _destIdx - 1)) {
      phase = AlightPhase.arrived;
    } else {
      // Distance alone is not enough: on a loop service the stop across
      // the road can be 30 m away while you are still 4 stops off.
      final near = stopsLeft <= 1;
      final wasWarned =
          previous == AlightPhase.oneStopBefore ||
          previous == AlightPhase.arriving;
      if (wasWarned && dist <= kAlightWarnMetres && _matched >= _destIdx - 1) {
        phase = AlightPhase.arriving;
      } else if (near || wasWarned) {
        phase = AlightPhase.oneStopBefore;
      } else {
        phase = AlightPhase.riding;
      }
    }

    return _last = AlightState(
      phase: phase,
      stopsLeft: stopsLeft,
      distanceToDestinationM: dist,
      destinationName: _destinationName,
    );
  }

  /// The state between fixes: lost location after 2 minutes without one,
  /// expired after 90 minutes.
  AlightState check(DateTime now) {
    final last =
        _last ??
        AlightState(
          phase: AlightPhase.riding,
          stopsLeft: 0,
          distanceToDestinationM: double.infinity,
          destinationName: _destinationName,
        );
    if (!now.isBefore(startedAt.add(kAlightMaxDuration))) {
      return last.withPhase(AlightPhase.expired);
    }
    if (last.isOver) return last;
    final fix = _lastFixAt;
    if (fix != null && now.difference(fix) > kAlightLostLocationAfter) {
      return last.withPhase(AlightPhase.lostFix);
    }
    return last;
  }
}
