import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/core/app_clock.dart';
import 'package:where_is_my_bus/core/platform_features.dart';
import 'package:where_is_my_bus/models/bus_route_stop.dart';
import 'package:where_is_my_bus/models/bus_service.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/screens/route_screen.dart';
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'package:where_is_my_bus/services/route_repository.dart';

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
    for (final (code, name) in [
      ('46009', 'Woodlands Int'),
      ('44229', 'Bt Batok Int'),
      ('01112', 'Opp Bugis Stn'),
    ]) {
      await stops.put(
        code,
        BusStop(
          busStopCode: code,
          description: name,
          latitude: 1.3,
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

  Widget app(Widget home) => MultiProvider(
    providers: [
      Provider<AppClock>.value(value: _Clock()),
      Provider.value(value: routes),
      Provider.value(value: cache),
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
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(const RouteScreen(serviceNo: '961')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More').first);
    await tester.pumpAndSettle();
    expect(find.text('Get-off alert here'), findsOneWidget);
  });

  testWidgets('no route data yet shows a message', (tester) async {
    await tester.pumpWidget(app(const RouteScreen(serviceNo: '999')));
    await tester.pumpAndSettle();
    expect(find.textContaining('still loading'), findsOneWidget);
  });
}
