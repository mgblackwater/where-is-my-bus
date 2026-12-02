import 'package:dio/dio.dart';
import '../models/bus_arrival.dart';
import '../models/bus_route_stop.dart';
import '../models/bus_service.dart';
import '../models/bus_stop.dart';

class LtaApiService {
  static const String _baseUrl = 'https://datamall2.mytransport.sg';
  static const String _busArrivalPath = '/ltaodataservice/v3/BusArrival';
  static const String _busStopsPath = '/ltaodataservice/BusStops';
  static const String _busRoutesPath = '/ltaodataservice/BusRoutes';
  static const String _busServicesPath = '/ltaodataservice/BusServices';
  static const int _pageSize = 500;

  final Dio _dio;

  LtaApiService({Dio? dio, String? apiKey})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: _baseUrl,
              headers: {
                'AccountKey': apiKey ?? '',
                'accept': 'application/json',
              },
            ),
          );

  Future<List<BusArrival>> fetchBusArrivals(
    String busStopCode, {
    String? serviceNo,
  }) async {
    final params = <String, dynamic>{'BusStopCode': busStopCode};
    if (serviceNo != null) {
      params['ServiceNo'] = serviceNo;
    }

    final response = await _dio.get(_busArrivalPath, queryParameters: params);
    final services = response.data['Services'] as List<dynamic>? ?? [];

    return services
        .map((s) => BusArrival.fromJson(s as Map<String, dynamic>))
        .toList();
  }

  Future<List<BusStop>> fetchAllBusStops() =>
      _fetchPaged(_busStopsPath, BusStop.fromJson);

  Future<List<BusRouteStop>> fetchAllBusRoutes() =>
      _fetchPaged(_busRoutesPath, BusRouteStop.fromJson);

  Future<List<BusService>> fetchAllBusServices() =>
      _fetchPaged(_busServicesPath, BusService.fromJson);

  /// LTA returns 500 rows per page; asks with `$skip` until a page is empty.
  Future<List<T>> _fetchPaged<T>(
    String path,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final all = <T>[];
    var skip = 0;

    while (true) {
      final params = <String, dynamic>{};
      if (skip > 0) {
        params['\$skip'] = skip;
      }

      final response = await _dio.get(path, queryParameters: params);
      final values = response.data['value'] as List<dynamic>? ?? [];

      if (values.isEmpty) break;

      all.addAll(values.map((v) => parse(v as Map<String, dynamic>)));
      skip += _pageSize;
    }

    return all;
  }
}
