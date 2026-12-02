import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../core/app_clock.dart';
import '../core/arrival_trust.dart' as trust_rules;
import '../core/arrival_trust.dart' show ArrivalTrust, StuckTracker;
import '../core/last_bus.dart' as last_bus;
import '../core/widget_snapshot.dart';
import '../models/bus_arrival.dart';
import '../models/bus_stop.dart';
import '../models/favourite.dart';
import '../services/bus_stop_cache_service.dart';
import '../services/favourites_service.dart';
import '../services/location_service.dart';
import '../services/lta_api_service.dart';
import '../services/review_prompt_service.dart';
import '../services/route_repository.dart';
import '../services/settings_service.dart';
import '../services/widget_service.dart';

/// Shown under Nearby Stops when location is off or not allowed.
const String kLocationOffMessage =
    'Search for a stop above, or turn on location.';

class HomeProvider extends ChangeNotifier {
  final LtaApiService _api;
  final FavouritesService _favouritesService;
  final BusStopCacheService _busStopCache;
  final LocationService _locationService;
  final RouteRepository? _routeRepository;
  final AppClock _clock;
  final SettingsService? _settings;
  final ReviewPromptService? _reviewPrompt;
  final WidgetService? _widgets;
  final StuckTracker _stuck = StuckTracker();

  /// When the favourites' arrivals were last fetched successfully.
  DateTime? _favouritesFetchedAt;
  DateTime? get favouritesFetchedAt => _favouritesFetchedAt;

  Map<String, List<BusArrival>> _favouriteArrivals = {};
  Map<String, List<BusArrival>> get favouriteArrivals => _favouriteArrivals;

  List<BusStop> _nearbyStops = [];
  List<BusStop> get nearbyStops => _nearbyStops;

  double? _currentLat;
  double? _currentLng;
  double? get currentLat => _currentLat;
  double? get currentLng => _currentLng;

  bool _isLoadingFavourites = false;
  bool get isLoadingFavourites => _isLoadingFavourites;

  bool _isLoadingNearby = false;
  bool get isLoadingNearby => _isLoadingNearby;

  String? _error;
  String? get error => _error;

  String? _locationError;
  String? get locationError => _locationError;

  Timer? _refreshTimer;

  HomeProvider({
    required LtaApiService api,
    required FavouritesService favouritesService,
    required BusStopCacheService busStopCache,
    required LocationService locationService,
    RouteRepository? routeRepository,
    AppClock clock = const AppClock(),
    SettingsService? settings,
    ReviewPromptService? reviewPrompt,
    WidgetService? widgetService,
  }) : _clock = clock,
       _widgets = widgetService,
       _settings = settings,
       _reviewPrompt = reviewPrompt,
       _api = api,
       _favouritesService = favouritesService,
       _busStopCache = busStopCache,
       _locationService = locationService,
       _routeRepository = routeRepository;

  /// Favourites as shown: grouped by time of day when [grouping] is on.
  List<Favourite> get favourites =>
      _favouritesService.ordered(now: _clock.now(), grouping: grouping);

  /// Favourites in your own order (for Edit mode).
  List<Favourite> get manualFavourites => _favouritesService.all;

  bool get grouping => _favouritesService.grouping;

  Future<void> setGrouping(bool on) async {
    await _favouritesService.setGrouping(on);
    await _favouritesChanged();
  }

  Future<void> renameFavourite(Favourite fav, String? name) async {
    await _favouritesService.rename(fav.key, name);
    await _favouritesChanged();
  }

  Future<void> setFavouriteGroup(Favourite fav, FavGroup? group) async {
    await _favouritesService.setGroup(fav.key, group);
    await _favouritesChanged();
  }

  Future<void> reorderFavourites(int oldIndex, int newIndex) async {
    await _favouritesService.reorder(oldIndex, newIndex);
    await _favouritesChanged();
  }

  Future<void> removeFavourite(Favourite fav) async {
    await _favouritesService.remove(fav.busStopCode, fav.serviceNo);
    await _favouritesChanged();
  }

  Future<void> _favouritesChanged() async {
    notifyListeners();
    await _publishWidget();
  }

  /// Hands the widgets the favourites as shown on Home, with the last good
  /// times. Never throws: widgets are an extra.
  Future<void> _publishWidget() async {
    final widgets = _widgets;
    if (widgets == null) return;
    try {
      final favs = favourites;
      await widgets.publishConfig(apiKey: widgets.apiKey, favs: favs);
      await widgets.publish(
        WidgetSnapshot.fromFavourites(
          favs,
          getArrivalForFavourite,
          fetchedAt: _favouritesFetchedAt ?? _clock.now(),
          now: _clock.now(),
        ),
      );
    } catch (_) {}
  }

  Future<void> init() async {
    await _busStopCache.loadStops();
    // Routes and services load after stops, without blocking Home.
    final routes = _routeRepository;
    if (routes != null) unawaited(routes.load());
    await refresh();
    _startAutoRefresh();
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => refreshFavouriteArrivals(),
    );
  }

  Future<void> refresh() async {
    await Future.wait([refreshFavouriteArrivals(), refreshNearbyStops()]);
  }

  Future<void> refreshFavouriteArrivals() async {
    final favs = _favouritesService.all;
    if (favs.isEmpty) {
      _favouriteArrivals = {};
      notifyListeners();
      return;
    }

    _isLoadingFavourites = true;
    _error = null;
    notifyListeners();

    try {
      final arrivals = <String, List<BusArrival>>{};
      final stopCodes = favs.map((f) => f.busStopCode).toSet();
      for (final stopCode in stopCodes) {
        arrivals[stopCode] = await _api.fetchBusArrivals(stopCode);
      }
      final now = _clock.now();
      _favouriteArrivals = arrivals;
      _favouritesFetchedAt = now;
      final anyLive = arrivals.values.any(
        (list) => list.any((a) => a.nextBus?.isLive == true),
      );
      if (anyLive) unawaited(_reviewPrompt?.onLiveTimes(now));
      await _publishWidget();
      for (final entry in arrivals.entries) {
        for (final a in entry.value) {
          final first = a.nextBus;
          if (first != null) {
            _stuck.observe(entry.key, a.serviceNo, first, now);
          }
        }
      }
    } catch (e) {
      _error = 'Failed to load arrival times';
      _reviewPrompt?.noteError();
    } finally {
      _isLoadingFavourites = false;
      notifyListeners();
    }
  }

  Future<void> refreshNearbyStops() async {
    _isLoadingNearby = true;
    _locationError = null;
    notifyListeners();

    try {
      final position = await _locationService.getCurrentPosition(
        request: _settings?.locationPromptAllowed ?? true,
      );
      _currentLat = position.latitude;
      _currentLng = position.longitude;
      _nearbyStops = _busStopCache.getNearbyStops(
        position.latitude,
        position.longitude,
      );
    } on LocationServiceDisabledException {
      _locationError = kLocationOffMessage;
    } on PermissionDeniedException {
      _locationError = kLocationOffMessage;
    } catch (e) {
      _locationError = 'Unable to get your location. Search for a stop above.';
    } finally {
      _isLoadingNearby = false;
      notifyListeners();
    }
  }

  BusArrival? getArrivalForFavourite(Favourite fav) {
    final arrivals = _favouriteArrivals[fav.busStopCode];
    if (arrivals == null) return null;
    return arrivals.cast<BusArrival?>().firstWhere(
      (a) => a!.serviceNo == fav.serviceNo,
      orElse: () => null,
    );
  }

  /// True when the favourites' times are older than 90 s.
  bool get favouritesStale {
    final at = _favouritesFetchedAt;
    return at != null && trust_rules.isStale(at, _clock.now());
  }

  /// Live, scheduled or stuck. Only a first bus can be stuck.
  ArrivalTrust trustOf(Favourite fav, BusArrival arrival, ArrivalInfo info) {
    if (!identical(info, arrival.nextBus)) {
      return info.isLive ? ArrivalTrust.live : ArrivalTrust.scheduled;
    }
    return _stuck.trustOf(fav.busStopCode, fav.serviceNo, info, _clock.now());
  }

  /// "Use my location" after "Search instead": allow the prompt and retry.
  Future<void> useLocation() async {
    await _settings?.allowLocationPrompt();
    await refreshNearbyStops();
  }

  /// True when this favourite's last bus today is within 30 minutes.
  bool lastBusSoon(Favourite fav) {
    final r = _routeRepository?.routeStop(fav.serviceNo, fav.busStopCode);
    return r != null && last_bus.lastBusSoon(r, last_bus.sgTime(_clock.now()));
  }

  double? distanceToStop(BusStop stop) {
    if (_currentLat == null || _currentLng == null) return null;
    return _busStopCache.distanceTo(_currentLat!, _currentLng!, stop);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
