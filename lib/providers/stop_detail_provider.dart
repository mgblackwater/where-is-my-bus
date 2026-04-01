import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/bus_arrival.dart';
import '../services/favourites_service.dart';
import '../services/lta_api_service.dart';

class StopDetailProvider extends ChangeNotifier {
  final LtaApiService _api;
  final FavouritesService _favouritesService;
  final String busStopCode;
  final String stopDescription;

  List<BusArrival> _arrivals = [];
  List<BusArrival> get arrivals => _arrivals;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _error;
  String? get error => _error;

  DateTime? _lastUpdated;
  DateTime? get lastUpdated => _lastUpdated;

  Timer? _refreshTimer;

  StopDetailProvider({
    required LtaApiService api,
    required FavouritesService favouritesService,
    required this.busStopCode,
    required this.stopDescription,
  })  : _api = api,
        _favouritesService = favouritesService;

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
      _arrivals = await _api.fetchBusArrivals(busStopCode);
      _lastUpdated = DateTime.now();
    } catch (e) {
      _error = 'Failed to load arrival times';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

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
