import '../models/bus_arrival.dart';
import 'constants.dart';
import 'geo.dart';

/// How far to trust an arrival time (spec F2).
enum ArrivalTrust { live, scheduled, stuck }

/// Notices a first bus that keeps saying "Arr" or "1 min" but does not move.
///
/// Call [observe] once per refresh with the first bus of a service at a
/// stop. After [kStuckRefreshes] observations in a row at ≤ 1 min with less
/// than [kStuckDistanceM] of movement, [trustOf] says [ArrivalTrust.stuck].
/// It resets when the estimate moves out by more than [kStuckResetJump].
class StuckTracker {
  final Map<String, _Track> _tracks = {};

  static String _key(String busStopCode, String serviceNo) =>
      '$busStopCode|$serviceNo';

  void observe(
    String busStopCode,
    String serviceNo,
    ArrivalInfo first,
    DateTime now,
  ) {
    final key = _key(busStopCode, serviceNo);
    final track = _tracks.putIfAbsent(key, _Track.new);

    final previous = track.lastEstimate;
    track.lastEstimate = first.estimatedArrival;
    if (previous != null &&
        first.estimatedArrival.difference(previous) > kStuckResetJump) {
      track.reset();
    }

    final near =
        first.estimatedArrival.difference(now) <= const Duration(minutes: 1);
    if (!near || !first.isLive) {
      track.reset();
      return;
    }

    final anchorLat = track.anchorLat;
    final anchorLng = track.anchorLng;
    if (track.count == 0 || anchorLat == null || anchorLng == null) {
      track
        ..count = 1
        ..anchorLat = first.lat
        ..anchorLng = first.lng;
      return;
    }
    final moved = distanceMeters(anchorLat, anchorLng, first.lat!, first.lng!);
    if (moved >= kStuckDistanceM) {
      track
        ..count = 1
        ..anchorLat = first.lat
        ..anchorLng = first.lng;
    } else {
      track.count++;
    }
  }

  ArrivalTrust trustOf(
    String busStopCode,
    String serviceNo,
    ArrivalInfo info,
    DateTime now,
  ) {
    if (!info.isLive) return ArrivalTrust.scheduled;
    final track = _tracks[_key(busStopCode, serviceNo)];
    final near =
        info.estimatedArrival.difference(now) <= const Duration(minutes: 1);
    if (track != null && near && track.count >= kStuckRefreshes) {
      return ArrivalTrust.stuck;
    }
    return ArrivalTrust.live;
  }

  void clear() => _tracks.clear();
}

class _Track {
  int count = 0;
  double? anchorLat;
  double? anchorLng;
  DateTime? lastEstimate;

  void reset() {
    count = 0;
    anchorLat = null;
    anchorLng = null;
  }
}

/// "Updated 12 s ago", then "Updated 2 min ago" from one minute on.
String ageLabel(Duration d) {
  final s = d.isNegative ? 0 : d.inSeconds;
  if (s < 60) return 'Updated $s s ago';
  return 'Updated ${s ~/ 60} min ago';
}

/// True when the data is older than [kStaleAfter].
bool isStale(DateTime fetchedAt, DateTime now) =>
    now.difference(fetchedAt) > kStaleAfter;
