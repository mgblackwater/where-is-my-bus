import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/app_clock.dart';
import '../core/arrival_trust.dart' as trust_rules;
import '../core/arrival_trust.dart' show ArrivalTrust, StuckTracker;
import '../models/bus_arrival.dart';
import '../services/favourites_service.dart';
import '../services/lta_api_service.dart';

class StopDetailProvider extends ChangeNotifier {
  final LtaApiService _api;
  final FavouritesService _favouritesService;
  final AppClock _clock;
  final String busStopCode;
  final String stopDescription;
  final StuckTracker _stuck = StuckTracker();

  /// The last good result; kept when a refresh fails.
  List<BusArrival> _arrivals = [];
  List<BusArrival> get arrivals => _arrivals;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  /// When [arrivals] were fetched.
  DateTime? _fetchedAt;
  DateTime? get fetchedAt => _fetchedAt;

  Timer? _refreshTimer;

  StopDetailProvider({
    required LtaApiService api,
    required FavouritesService favouritesService,
    required this.busStopCode,
    required this.stopDescription,
    AppClock clock = const AppClock(),
  }) : _api = api,
       _favouritesService = favouritesService,
       _clock = clock;

  Future<void> init() async {
    await refresh();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => refresh(),
    );
  }

  Future<void> refresh() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final arrivals = await _api.fetchBusArrivals(busStopCode);
      final now = _clock.now();
      _arrivals = arrivals;
      _fetchedAt = now;
      for (final a in arrivals) {
        final first = a.nextBus;
        if (first != null) _stuck.observe(busStopCode, a.serviceNo, first, now);
      }
    } catch (e) {
      _error = 'Failed to load arrival times';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// True when the shown times are older than 90 s.
  bool get isStale {
    final at = _fetchedAt;
    return at != null && trust_rules.isStale(at, _clock.now());
  }

  /// Live, scheduled or stuck. Only a first bus can be stuck.
  ArrivalTrust trustOf(BusArrival arrival, ArrivalInfo info) {
    final now = _clock.now();
    if (!identical(info, arrival.nextBus)) {
      return info.isLive ? ArrivalTrust.live : ArrivalTrust.scheduled;
    }
    return _stuck.trustOf(busStopCode, arrival.serviceNo, info, now);
  }

  bool get hasScheduled => _arrivals.any(
    (a) =>
        [a.nextBus, a.nextBus2, a.nextBus3].any((i) => i != null && !i.isLive),
  );

  bool isFavourite(String serviceNo) {
    return _favouritesService.isFavourite(busStopCode, serviceNo);
  }

  Future<void> toggleFavourite(String serviceNo) async {
    await _favouritesService.toggle(
      busStopCode: busStopCode,
      serviceNo: serviceNo,
      stopDescription: stopDescription,
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
