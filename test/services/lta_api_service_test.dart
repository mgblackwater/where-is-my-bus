import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';

class FakeInterceptor extends Interceptor {
  final Map<String, dynamic> Function(String path, Map<String, dynamic>? params)
  handler;

  FakeInterceptor(this.handler);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler_) {
    final data = handler(options.path, options.queryParameters);
    handler_.resolve(
      Response(requestOptions: options, statusCode: 200, data: data),
    );
  }
}

void main() {
  group('LtaApiService', () {
    late Dio dio;
    late LtaApiService service;

    test('fetchBusArrivals parses response correctly', () async {
      dio = Dio(BaseOptions(baseUrl: 'https://datamall2.mytransport.sg'));
      dio.interceptors.add(
        FakeInterceptor((path, params) {
          expect(path, contains('BusArrival'));
          expect(params?['BusStopCode'], '83139');
          return {
            'Services': [
              {
                'ServiceNo': '15',
                'Operator': 'GAS',
                'NextBus': {
                  'EstimatedArrival': '2026-04-01T16:41:48+08:00',
                  'Load': 'SEA',
                  'Feature': 'WAB',
                  'Type': 'SD',
                },
                'NextBus2': {
                  'EstimatedArrival': '2026-04-01T16:50:00+08:00',
                  'Load': 'SDA',
                  'Feature': '',
                  'Type': 'DD',
                },
                'NextBus3': {
                  'EstimatedArrival': '',
                  'Load': '',
                  'Feature': '',
                  'Type': '',
                },
              },
            ],
          };
        }),
      );
      service = LtaApiService(dio: dio);

      final arrivals = await service.fetchBusArrivals('83139');

      expect(arrivals, hasLength(1));
      expect(arrivals[0].serviceNo, '15');
      expect(arrivals[0].nextBus, isNotNull);
      expect(arrivals[0].nextBus!.load, 'SEA');
      expect(arrivals[0].nextBus2, isNotNull);
      expect(arrivals[0].nextBus3, isNull);
    });

    test('fetchAllBusStops paginates until empty', () async {
      var callCount = 0;
      dio = Dio(BaseOptions(baseUrl: 'https://datamall2.mytransport.sg'));
      dio.interceptors.add(
        FakeInterceptor((path, params) {
          callCount++;
          final skip = params?['\$skip'] as int? ?? 0;
          if (skip == 0) {
            return {
              'value': [
                {
                  'BusStopCode': '01012',
                  'RoadName': 'Victoria St',
                  'Description': 'Hotel Grand Pacific',
                  'Latitude': 1.29685,
                  'Longitude': 103.853,
                },
              ],
            };
          }
          return {'value': []};
        }),
      );
      service = LtaApiService(dio: dio);

      final stops = await service.fetchAllBusStops();

      expect(stops, hasLength(1));
      expect(stops[0].busStopCode, '01012');
      expect(callCount, 2);
    });
    test('fetchAllBusRoutes pages until empty', () async {
      final skips = <int>[];
      dio = Dio(BaseOptions(baseUrl: 'https://datamall2.mytransport.sg'));
      dio.interceptors.add(
        FakeInterceptor((path, params) {
          expect(path, '/ltaodataservice/BusRoutes');
          final skip = params?['\$skip'] as int? ?? 0;
          skips.add(skip);
          if (skip >= 1000) return {'value': []};
          return {
            'value': [
              {
                'ServiceNo': '10',
                'Operator': 'SBST',
                'Direction': 1,
                'StopSequence': skip ~/ 500 + 1,
                'BusStopCode': '7500$skip',
                'Distance': 1.5,
                'WD_FirstBus': '0500',
                'WD_LastBus': '2300',
                'SAT_FirstBus': '0500',
                'SAT_LastBus': '2300',
                'SUN_FirstBus': '-',
                'SUN_LastBus': '-',
              },
            ],
          };
        }),
      );
      service = LtaApiService(dio: dio);

      final routes = await service.fetchAllBusRoutes();

      expect(skips, [0, 500, 1000]);
      expect(routes, hasLength(2));
      expect(routes[1].stopSequence, 2);
      expect(routes[0].distanceKm, 1.5);
      expect(routes[0].sunFirst, '-');
    });

    test('fetchAllBusServices parses services', () async {
      dio = Dio(BaseOptions(baseUrl: 'https://datamall2.mytransport.sg'));
      dio.interceptors.add(
        FakeInterceptor((path, params) {
          expect(path, '/ltaodataservice/BusServices');
          final skip = params?['\$skip'] as int? ?? 0;
          if (skip > 0) return {'value': []};
          return {
            'value': [
              {
                'ServiceNo': '961M',
                'Operator': 'SMRT',
                'Direction': 2,
                'Category': 'TRUNK',
                'OriginCode': '46009',
                'DestinationCode': '01112',
              },
            ],
          };
        }),
      );
      service = LtaApiService(dio: dio);

      final services = await service.fetchAllBusServices();

      expect(services, hasLength(1));
      expect(services[0].serviceNo, '961M');
      expect(services[0].direction, 2);
      expect(services[0].originCode, '46009');
    });
  });
}
