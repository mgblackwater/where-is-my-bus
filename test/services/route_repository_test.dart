import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:where_is_my_bus/models/bus_route_stop.dart';
import 'package:where_is_my_bus/models/bus_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'package:where_is_my_bus/services/route_repository.dart';

class FakeRoutesApi extends LtaApiService {
  List<BusRouteStop> routes;
  List<BusService> services;
  bool fail = false;
  int calls = 0;

  FakeRoutesApi(this.routes, this.services) : super(apiKey: 'fake');

  @override
  Future<List<BusRouteStop>> fetchAllBusRoutes() async {
    calls++;
    if (fail) throw Exception('LTA down');
    return routes;
  }

  @override
  Future<List<BusService>> fetchAllBusServices() async {
    if (fail) throw Exception('LTA down');
    return services;
  }
}

BusRouteStop _rs(String svc, int dir, int seq, String stop) => BusRouteStop(
  serviceNo: svc,
  operator: 'SBST',
  direction: dir,
  stopSequence: seq,
  busStopCode: stop,
  distanceKm: seq * 0.5,
  wdFirst: '0530',
  wdLast: '2330',
  satFirst: '0530',
  satLast: '2330',
  sunFirst: '-',
  sunLast: '-',
);

BusService _svc(String no, int dir) => BusService(
  serviceNo: no,
  operator: 'SBST',
  category: 'TRUNK',
  direction: dir,
  originCode: '10009',
  destinationCode: '75009',
);

void main() {
  late Directory dir;
  late Box<dynamic> routesBox;
  late Box<BusService> servicesBox;
  late Box<dynamic> meta;
  var n = 0;

  setUpAll(() {
    RouteRepository.registerAdapters();
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('routes');
    Hive.init(dir.path);
    n++;
    routesBox = await Hive.openBox<dynamic>('routes_$n');
    servicesBox = await Hive.openBox<BusService>('services_$n');
    meta = await Hive.openBox<dynamic>('meta_$n');
  });

  tearDown(() async {
    await Hive.close();
  });

  RouteRepository repo(FakeRoutesApi api) => RouteRepository(
    api: api,
    routesBox: routesBox,
    servicesBox: servicesBox,
    metaBox: meta,
  );

  final routes = [
    _rs('10', 1, 3, '75009'),
    _rs('10', 1, 1, '10009'),
    _rs('10', 1, 2, '01012'),
    _rs('10', 2, 1, '75009'),
    _rs('2', 1, 1, '01012'),
    _rs('NR1', 1, 1, '01012'),
    _rs('961M', 1, 1, '46009'),
    _rs('10e', 1, 1, '01012'),
    _rs('961', 1, 1, '46009'),
  ];

  test('route() sorted by sequence', () async {
    final r = repo(FakeRoutesApi(routes, [_svc('10', 1)]));
    await r.load(now: DateTime(2026, 12, 1));

    expect(r.route('10', 1).map((s) => s.busStopCode), [
      '10009',
      '01012',
      '75009',
    ]);
    expect(r.route('10', 3), isEmpty);
    expect(r.directions('10'), [1, 2]);
    expect(r.service('10', 1)!.destinationCode, '75009');
    expect(r.service('10', 2), isNull);
  });

  test('allServiceNos natural order', () async {
    final r = repo(FakeRoutesApi(routes, []));
    await r.load(now: DateTime(2026, 12, 1));

    expect(r.allServiceNos(), ['2', '10', '10e', '961', '961M', 'NR1']);
  });

  test('servicesAtStop', () async {
    final r = repo(FakeRoutesApi(routes, []));
    await r.load(now: DateTime(2026, 12, 1));

    expect(r.servicesAtStop('01012'), {'10', '2', 'NR1', '10e'});
    expect(r.servicesAtStop('00000'), isEmpty);
  });

  test('survives a restart from the Hive boxes', () async {
    final api = FakeRoutesApi(routes, [_svc('10', 1)]);
    await repo(api).load(now: DateTime(2026, 12, 1));

    final again = repo(api);
    await again.load(now: DateTime(2026, 12, 2));

    expect(api.calls, 1);
    expect(again.route('10', 1), hasLength(3));
    expect(again.service('10', 1), isNotNull);
  });

  test('refreshes when older than 7 days, not before', () async {
    final api = FakeRoutesApi(routes, []);
    final t0 = DateTime(2026, 12, 1);
    await repo(api).load(now: t0);

    await repo(api).load(now: t0.add(const Duration(days: 6)));
    expect(api.calls, 1);

    api.routes = [_rs('10', 1, 1, '10009')];
    final r = repo(api);
    await r.load(now: t0.add(const Duration(days: 8)));
    expect(api.calls, 2);
    expect(r.route('10', 1), hasLength(1));
    expect(r.route('2', 1), isEmpty);
  });

  test('failed load throws nothing and keeps the old data', () async {
    final api = FakeRoutesApi(routes, []);
    await repo(api).load(now: DateTime(2026, 11, 1));

    api.fail = true;
    final r = repo(api);
    await r.load(now: DateTime(2026, 12, 1));

    expect(api.calls, 2);
    expect(r.route('10', 1), hasLength(3));
  });

  test('failed first load leaves an empty repository', () async {
    final api = FakeRoutesApi(routes, [])..fail = true;
    final r = repo(api);
    await r.load(now: DateTime(2026, 12, 1));

    expect(r.allServiceNos(), isEmpty);
    expect(r.servicesAtStop('01012'), isEmpty);
  });
}
