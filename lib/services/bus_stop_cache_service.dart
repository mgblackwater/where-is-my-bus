import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import '../core/constants.dart';
import '../models/bus_stop.dart';
import 'lta_api_service.dart';

class BusStopCacheService {
  /// Key in the `meta` box holding the last download time (ms since epoch).
  static const String fetchedAtKey = 'stops_fetched_at';

  final LtaApiService _api;
  final Box<BusStop> _box;
  final Box<dynamic>? _meta;
  Future<void>? _pendingRefresh;

  BusStopCacheService({
    required LtaApiService api,
    required Box<BusStop> box,
    Box<dynamic>? metaBox,
  }) : _api = api,
       _box = box,
       _meta = metaBox;

  bool get isEmpty => _box.isEmpty;

  List<BusStop> get all => _box.values.toList();

  /// When the stop list was last downloaded. Null for a v1 cache.
  DateTime? get fetchedAt {
    final ms = _meta?.get(fetchedAtKey);
    return ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  /// The background refresh started by the last [loadStops], if any.
  @visibleForTesting
  Future<void>? get pendingRefresh => _pendingRefresh;

  /// Downloads the stops when there are none. Otherwise, when the list is
  /// older than [kStopRefreshAge] (or its age is unknown), refreshes it in
  /// the background; a failed or empty refresh keeps the old list.
  Future<void> loadStops({DateTime? now}) async {
    final at = now ?? DateTime.now();
    if (_box.isEmpty) {
      await _download(at);
      return;
    }
    final last = fetchedAt;
    if (last != null && at.difference(last) <= kStopRefreshAge) return;
    if (_pendingRefresh != null) return;
    _pendingRefresh = _download(
      at,
    ).catchError((Object _) {}).whenComplete(() => _pendingRefresh = null);
  }

  Future<void> _download(DateTime at) async {
    final stops = await _api.fetchAllBusStops();
    if (stops.isEmpty) return;
    final entries = <String, BusStop>{
      for (final stop in stops) stop.busStopCode: stop,
    };
    final gone = _box.keys.where((k) => !entries.containsKey(k)).toList();
    await _box.putAll(entries);
    await _box.deleteAll(gone);
    await _meta?.put(fetchedAtKey, at.millisecondsSinceEpoch);
  }

  BusStop? getStop(String busStopCode) => _box.get(busStopCode);

  List<BusStop> getNearbyStops(
    double lat,
    double lng, {
    double radiusMeters = 500,
  }) {
    final stops = _box.values.where((stop) {
      final distance = _distanceMeters(lat, lng, stop.latitude, stop.longitude);
      return distance <= radiusMeters;
    }).toList();

    stops.sort((a, b) {
      final distA = _distanceMeters(lat, lng, a.latitude, a.longitude);
      final distB = _distanceMeters(lat, lng, b.latitude, b.longitude);
      return distA.compareTo(distB);
    });

    return stops;
  }

  static double _distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadius = 6371000.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  static double _toRadians(double degrees) => degrees * pi / 180;

  double distanceTo(double lat, double lng, BusStop stop) {
    return _distanceMeters(lat, lng, stop.latitude, stop.longitude);
  }
}
