import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/core/app_clock.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/models/bus_route_stop.dart';
import 'package:where_is_my_bus/models/bus_service.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/providers/home_provider.dart';
import 'package:where_is_my_bus/screens/home_screen.dart';
import 'package:where_is_my_bus/screens/service_stops_screen.dart';
import 'package:where_is_my_bus/screens/stop_detail_screen.dart';
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/favourites_service.dart';
import 'package:where_is_my_bus/services/hint_service.dart';
import 'package:where_is_my_bus/services/location_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'package:where_is_my_bus/services/recent_service.dart';
import 'package:where_is_my_bus/services/route_repository.dart';
import 'package:where_is_my_bus/services/search_service.dart';

class _FakeApi extends LtaApiService {
  _FakeApi() : super(apiKey: 'fake');

  @override
  Future<List<BusArrival>> fetchBusArrivals(
    String busStopCode, {
    String? serviceNo,
  }) async => [];

  @override
  Future<List<BusStop>> fetchAllBusStops() async => [];

  @override
  Future<List<BusRouteStop>> fetchAllBusRoutes() async => [];

  @override
  Future<List<BusService>> fetchAllBusServices() async => [];
}

class _DeniedLocation extends LocationService {
  @override
  Future<Position> getCurrentPosition({bool request = true}) async =>
      throw const PermissionDeniedException('denied');
}

BusRouteStop _rs(int seq, String stop) => BusRouteStop(
  serviceNo: '961',
  operator: 'SMRT',
  direction: 1,
  stopSequence: seq,
  busStopCode: stop,
  distanceKm: 0,
  wdFirst: '0600',
  wdLast: '2330',
  satFirst: '0600',
  satLast: '2330',
  sunFirst: '0600',
  sunLast: '2330',
);

void main() {
  late Box<BusStop> stopsBox;
  late Box<Favourite> favBox;
  late Box<dynamic> meta;
  late Box<dynamic> recentBox;
  late Box<dynamic> routesBox;
  late Box<BusService> servicesBox;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('search_widget');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(BusStopAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(FavouriteAdapter());
    RouteRepository.registerAdapters();
    stopsBox = await Hive.openBox<BusStop>('stops');
    favBox = await Hive.openBox<Favourite>('favs');
    meta = await Hive.openBox<dynamic>('meta');
    recentBox = await Hive.openBox<dynamic>('recent');
    routesBox = await Hive.openBox<dynamic>('routes');
    servicesBox = await Hive.openBox<BusService>('services');
    await stopsBox.putAll({
      '44229': BusStop(
        busStopCode: '44229',
        roadName: 'Bt Batok Ctrl',
        description: 'Bt Batok Int',
        latitude: 1.35,
        longitude: 103.75,
      ),
      '44221': BusStop(
        busStopCode: '44221',
        roadName: 'Bt Batok West Ave 6',
        description: 'Opp Blk 123',
        latitude: 1.34,
        longitude: 103.74,
      ),
    });
    final now = DateTime.now().millisecondsSinceEpoch;
    await meta.put(BusStopCacheService.fetchedAtKey, now);
    await meta.put(RouteRepository.fetchedAtKey, now);
    await routesBox.put('961|1', [_rs(1, '44221'), _rs(2, '44229')]);
    // Seeded here: Hive writes made inside testWidgets' fake async never
    // flush, and a later real write would wait behind them.
    await RecentService(box: recentBox).add('44221');
  });

  Future<void> pumpHome(WidgetTester tester) async {
    final api = _FakeApi();
    final cache = BusStopCacheService(api: api, box: stopsBox, metaBox: meta);
    final favs = FavouritesService(box: favBox);
    final routes = RouteRepository(
      api: api,
      routesBox: routesBox,
      servicesBox: servicesBox,
      metaBox: meta,
    );
    await tester.runAsync(() => routes.load());
    final location = _DeniedLocation();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppClock>.value(value: const AppClock()),
          Provider.value(value: HintService()),
          Provider<LtaApiService>.value(value: api),
          Provider.value(value: favs),
          Provider.value(value: cache),
          Provider<LocationService>.value(value: location),
          Provider.value(value: routes),
          Provider.value(value: RecentService(box: recentBox)),
          Provider.value(
            value: SearchService(
              stops: () => cache.all,
              services: routes.allServiceNos,
            ),
          ),
          ChangeNotifierProvider(
            create: (_) => HomeProvider(
              api: api,
              favouritesService: favs,
              busStopCache: cache,
              locationService: location,
              routeRepository: routes,
            ),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  testWidgets('location denied: search 44229 and open Stop Detail', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(
      find.text('Search for a stop above, or turn on location.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), '44229');
    await tester.pumpAndSettle();

    expect(find.text('Bt Batok Int'), findsOneWidget);
    expect(find.text('Favourites'), findsNothing);

    await tester.tap(find.text('Bt Batok Int'));
    await tester.pumpAndSettle();

    expect(find.byType(StopDetailScreen), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('tapping a service opens ServiceStopsScreen', (tester) async {
    await pumpHome(tester);

    await tester.enterText(find.byType(TextField), '961');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bus 961'));
    await tester.pumpAndSettle();

    expect(find.byType(ServiceStopsScreen), findsOneWidget);
    expect(find.text('Opp Blk 123'), findsOneWidget);
    expect(find.text('Bt Batok Int'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('recent stops show when the field is focused and empty', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text('Recent'), findsNothing);
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();

    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Opp Blk 123'), findsOneWidget);
    await unmount(tester);
  });
}
