import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/core/app_clock.dart';
import 'package:where_is_my_bus/core/platform_features.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/models/bus_route_stop.dart';
import 'package:where_is_my_bus/models/bus_service.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/screens/route_screen.dart';
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'package:where_is_my_bus/services/route_repository.dart';
import 'package:where_is_my_bus/services/alight_alert_service.dart';
import 'package:where_is_my_bus/services/tile_config.dart';

import '../services/alight_alert_service_test.dart' show FakeSession;
import '../services/arrival_alert_service_test.dart' show FakeReminders;

import 'package:where_is_my_bus/widgets/route_map.dart';

class _LiveApi extends LtaApiService {
  int calls = 0;
  _LiveApi() : super(apiKey: 'fake');

  @override
  Future<List<BusArrival>> fetchBusArrivals(
    String busStopCode, {
    String? serviceNo,
  }) async {
    calls++;
    return [
      BusArrival(
        serviceNo: '961',
        operator: 'SMRT',
        nextBus: ArrivalInfo(
          estimatedArrival: DateTime.now().add(
            const Duration(minutes: 4, seconds: 30),
          ),
          load: 'SEA',
          feature: '',
          type: 'SD',
          monitored: true,
          lat: 1.31,
          lng: 103.8,
        ),
      ),
    ];
  }
}

class _Clock extends AppClock {
  @override
  DateTime now() => DateTime.utc(2026, 12, 4, 2); // Fri 10:00 in SG
}

BusRouteStop _rs(int dir, int seq, String stop) => BusRouteStop(
  serviceNo: '961',
  operator: 'SMRT',
  direction: dir,
  stopSequence: seq,
  busStopCode: stop,
  distanceKm: seq.toDouble(),
  wdFirst: '0530',
  wdLast: '2335',
  satFirst: '0600',
  satLast: '0030',
  sunFirst: '-',
  sunLast: '-',
);

void main() {
  late RouteRepository routes;
  late BusStopCacheService cache;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('route_screen');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(BusStopAdapter());
    RouteRepository.registerAdapters();
    final stops = await Hive.openBox<BusStop>('stops');
    final meta = await Hive.openBox<dynamic>('meta');
    final routesBox = await Hive.openBox<dynamic>('routes');
    final services = await Hive.openBox<BusService>('services');
    for (final (code, name, lat) in [
      ('46009', 'Woodlands Int', 1.30),
      ('44229', 'Bt Batok Int', 1.32),
      ('01112', 'Opp Bugis Stn', 1.34),
    ]) {
      await stops.put(
        code,
        BusStop(
          busStopCode: code,
          description: name,
          latitude: lat,
          longitude: 103.8,
        ),
      );
    }
    await routesBox.put('961|1', [
      _rs(1, 1, '46009'),
      _rs(1, 2, '44229'),
      _rs(1, 3, '01112'),
    ]);
    await routesBox.put('961|2', [_rs(2, 1, '01112'), _rs(2, 2, '46009')]);
    await services.put(
      '961|1',
      const BusService(
        serviceNo: '961',
        operator: 'SMRT',
        category: 'TRUNK',
        direction: 1,
        originCode: '46009',
        destinationCode: '01112',
      ),
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    await meta.put(RouteRepository.fetchedAtKey, now);
    final api = LtaApiService(apiKey: 'fake');
    routes = RouteRepository(
      api: api,
      routesBox: routesBox,
      servicesBox: services,
      metaBox: meta,
    );
    await routes.load();
    cache = BusStopCacheService(api: api, box: stops, metaBox: meta);
  });

  tearDown(() => PlatformFeatures.debugOverride = null);

  late _LiveApi liveApi;
  setUp(() => liveApi = _LiveApi());

  Widget app(Widget home, {AlightAlertService? alight}) => MultiProvider(
    providers: [
      if (alight != null) Provider.value(value: alight),
      Provider<AppClock>.value(value: _Clock()),
      Provider.value(value: routes),
      Provider.value(value: cache),
      Provider<LtaApiService>.value(value: liveApi),
      Provider.value(value: TileConfig.offline()),
    ],
    child: MaterialApp(home: home),
  );

  testWidgets('route shows both directions with the origin stop highlighted', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(const RouteScreen(serviceNo: '961', fromStopCode: '44229')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bus 961'), findsOneWidget);
    expect(find.textContaining('SMRT'), findsOneWidget);
    expect(find.textContaining('Trunk'), findsOneWidget);
    expect(find.byType(Tab), findsNWidgets(2));
    expect(find.text('To Opp Bugis Stn'), findsOneWidget);
    expect(find.text('To Woodlands Int'), findsOneWidget);

    expect(find.text('Bt Batok Int'), findsOneWidget);
    expect(find.text('Your stop'), findsOneWidget);
    // Friday: weekday times.
    expect(find.textContaining('First 05:30'), findsWidgets);
    expect(find.textContaining('Last 23:35'), findsWidgets);

    await tester.tap(find.text('To Woodlands Int'));
    await tester.pumpAndSettle();
    expect(find.text('Bt Batok Int'), findsNothing);
    expect(find.text('Your stop'), findsNothing);
  });

  testWidgets('a row expands to show the other day types', (tester) async {
    await tester.pumpWidget(app(const RouteScreen(serviceNo: '961')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bt Batok Int'));
    await tester.pumpAndSettle();
    expect(find.text('Saturday'), findsOneWidget);
    expect(find.textContaining('00:30'), findsOneWidget);
    expect(find.text('Sunday & public holidays'), findsOneWidget);
    expect(find.text('No service'), findsWidgets);
  });

  testWidgets('get-off alert shows only where it has shipped', (tester) async {
    await tester.pumpWidget(app(const RouteScreen(serviceNo: '961')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More').first);
    await tester.pumpAndSettle();
    expect(find.text('Open stop'), findsOneWidget);
    expect(find.text('Get-off alert here'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    PlatformFeatures.debugOverride = const PlatformFeatures(alightAlert: true);
    final alight = _SpyAlight(routes, cache);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      app(const RouteScreen(serviceNo: '961'), alight: alight),
    );
    await tester.pumpAndSettle();
    // The second stop, Bt Batok Int.
    await tester.tap(find.byTooltip('More').at(1));
    await tester.pumpAndSettle();
    expect(find.text('Get-off alert here'), findsOneWidget);

    await tester.tap(find.text('Get-off alert here'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(alight.starts, [('961', 1, '44229')]);
    expect(find.textContaining('Get-off alert on'), findsOneWidget);
    alight.dispose();
    // Let the SnackBar time out before the test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('map toggle shows the route map with live buses', (tester) async {
    await tester.pumpWidget(
      app(const RouteScreen(serviceNo: '961', fromStopCode: '44229')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Map'));
    await tester.pumpAndSettle();
    expect(find.byType(RouteMap), findsOneWidget);
    expect(find.text('4 min'), findsOneWidget);
    expect(liveApi.calls, 1);

    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(liveApi.calls, 2);

    await tester.tap(find.byTooltip('List'));
    await tester.pumpAndSettle();
    expect(find.byType(RouteMap), findsNothing);
    await tester.pump(const Duration(seconds: 60));
    expect(liveApi.calls, 2, reason: 'polling stops with the map');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no route data yet shows a message', (tester) async {
    await tester.pumpWidget(app(const RouteScreen(serviceNo: '999')));
    await tester.pumpAndSettle();
    expect(find.textContaining('still loading'), findsOneWidget);
  });
}

/// Records the start call; the service itself has its own tests.
class _SpyAlight extends AlightAlertService {
  final List<(String, int, String)> starts = [];

  _SpyAlight(RouteRepository routes, BusStopCacheService cache)
    : super(
        session: FakeSession(),
        reminders: FakeReminders(),
        routeOf: routes.route,
        stopOf: cache.getStop,
      );

  @override
  Future<bool> start({
    required String serviceNo,
    required int direction,
    required String destinationCode,
  }) async {
    starts.add((serviceNo, direction, destinationCode));
    return true;
  }
}
