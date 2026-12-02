import 'package:hive/hive.dart';
import '../core/constants.dart';
import '../models/bus_route_stop.dart';
import '../models/bus_service.dart';
import 'lta_api_service.dart';

/// Bus routes and services from LTA, cached in Hive and refreshed weekly.
///
/// `routes` holds one `List<BusRouteStop>` per `serviceNo|direction`;
/// `services` holds one [BusService] per `serviceNo|direction`.
/// A failed download keeps what was there and shows nothing in the UI.
class RouteRepository {
  static const String fetchedAtKey = 'routes_fetched_at';

  final LtaApiService _api;
  final Box<dynamic> _routesBox;
  final Box<BusService> _servicesBox;
  final Box<dynamic> _meta;

  Map<String, List<BusRouteStop>> _routes = {};
  Map<String, Set<String>> _byStop = {};
  List<String> _serviceNos = [];

  RouteRepository({
    required LtaApiService api,
    required Box<dynamic> routesBox,
    required Box<BusService> servicesBox,
    required Box<dynamic> metaBox,
  }) : _api = api,
       _routesBox = routesBox,
       _servicesBox = servicesBox,
       _meta = metaBox;

  static void registerAdapters() {
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(BusRouteStopAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(BusServiceAdapter());
    }
  }

  DateTime? get fetchedAt {
    final ms = _meta.get(fetchedAtKey);
    return ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  /// Loads the cache, then downloads when it is empty or older than
  /// [kStopRefreshAge]. Never throws.
  Future<void> load({DateTime? now}) async {
    _index();
    final at = now ?? DateTime.now();
    final last = fetchedAt;
    final fresh =
        _routesBox.isNotEmpty &&
        last != null &&
        at.difference(last) <= kStopRefreshAge;
    if (fresh) return;
    try {
      await _download(at);
      _index();
    } catch (_) {
      // Keep the old data; routes are an extra, not a blocker.
    }
  }

  Future<void> _download(DateTime at) async {
    final rows = await _api.fetchAllBusRoutes();
    final services = await _api.fetchAllBusServices();
    if (rows.isEmpty) return;

    final grouped = <String, List<BusRouteStop>>{};
    for (final r in rows) {
      grouped.putIfAbsent(_key(r.serviceNo, r.direction), () => []).add(r);
    }
    for (final list in grouped.values) {
      list.sort((a, b) => a.stopSequence.compareTo(b.stopSequence));
    }

    await _routesBox.clear();
    await _routesBox.putAll(grouped);
    if (services.isNotEmpty) {
      await _servicesBox.clear();
      await _servicesBox.putAll({
        for (final s in services) _key(s.serviceNo, s.direction): s,
      });
    }
    await _meta.put(fetchedAtKey, at.millisecondsSinceEpoch);
  }

  void _index() {
    final routes = <String, List<BusRouteStop>>{};
    final byStop = <String, Set<String>>{};
    final nos = <String>{};
    for (final key in _routesBox.keys) {
      final list = (_routesBox.get(key) as List).cast<BusRouteStop>();
      routes[key as String] = list;
      for (final r in list) {
        nos.add(r.serviceNo);
        byStop.putIfAbsent(r.busStopCode, () => {}).add(r.serviceNo);
      }
    }
    _routes = routes;
    _byStop = byStop;
    _serviceNos = nos.toList()..sort(compareServiceNos);
  }

  static String _key(String serviceNo, int direction) =>
      '$serviceNo|$direction';

  /// Stops of one direction of a service, in travel order.
  List<BusRouteStop> route(String serviceNo, int direction) =>
      List.unmodifiable(_routes[_key(serviceNo, direction)] ?? const []);

  List<int> directions(String serviceNo) {
    final dirs = <int>[];
    for (final d in [1, 2]) {
      if (_routes.containsKey(_key(serviceNo, d))) dirs.add(d);
    }
    return dirs;
  }

  Set<String> servicesAtStop(String busStopCode) =>
      Set.unmodifiable(_byStop[busStopCode] ?? const <String>{});

  /// Every service number in natural order: 2 < 10 < 10e < 961 < 961M < NR1.
  List<String> allServiceNos() => List.unmodifiable(_serviceNos);

  /// The route row for a service at a stop (the first direction that
  /// serves it), or null.
  BusRouteStop? routeStop(String serviceNo, String busStopCode) {
    for (final d in directions(serviceNo)) {
      for (final r in route(serviceNo, d)) {
        if (r.busStopCode == busStopCode) return r;
      }
    }
    return null;
  }

  BusService? service(String serviceNo, int direction) =>
      _servicesBox.get(_key(serviceNo, direction));
}

final RegExp _serviceNoParts = RegExp(r'^([A-Za-z]*)(\d*)(.*)$');

/// Natural order for service numbers: plain numbers first (by value, then
/// suffix), then lettered ones (by prefix, number, suffix).
int compareServiceNos(String a, String b) {
  final ma = _serviceNoParts.firstMatch(a)!;
  final mb = _serviceNoParts.firstMatch(b)!;
  final pa = ma.group(1)!.toUpperCase();
  final pb = mb.group(1)!.toUpperCase();
  if (pa != pb) {
    if (pa.isEmpty) return -1;
    if (pb.isEmpty) return 1;
    return pa.compareTo(pb);
  }
  final na = int.tryParse(ma.group(2)!) ?? -1;
  final nb = int.tryParse(mb.group(2)!) ?? -1;
  if (na != nb) return na.compareTo(nb);
  return ma.group(3)!.toUpperCase().compareTo(mb.group(3)!.toUpperCase());
}
