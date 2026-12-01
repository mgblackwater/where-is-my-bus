import 'dart:math';
import 'package:hive/hive.dart';
import '../models/bus_stop.dart';
import 'lta_api_service.dart';

class BusStopCacheService {
  final LtaApiService _api;
  final Box<BusStop> _box;

  BusStopCacheService({required LtaApiService api, required Box<BusStop> box})
    : _api = api,
      _box = box;

  bool get isEmpty => _box.isEmpty;

  Future<void> loadStops({bool force = false}) async {
    if (!force && _box.isNotEmpty) return;

    final stops = await _api.fetchAllBusStops();
    final entries = <String, BusStop>{};
    for (final stop in stops) {
      entries[stop.busStopCode] = stop;
    }
    await _box.putAll(entries);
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
