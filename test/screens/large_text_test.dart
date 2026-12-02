import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/core/app_clock.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/providers/home_provider.dart';
import 'package:where_is_my_bus/screens/home_screen.dart';
import 'package:where_is_my_bus/screens/stop_detail_screen.dart';
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/favourites_service.dart';
import 'package:where_is_my_bus/services/hint_service.dart';
import 'package:where_is_my_bus/services/location_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'package:where_is_my_bus/services/recent_service.dart';
import 'package:where_is_my_bus/services/search_service.dart';
import 'package:where_is_my_bus/services/settings_service.dart';

ArrivalInfo _bus(int minutes, {bool live = true, String feature = 'WAB'}) =>
    ArrivalInfo(
      estimatedArrival: DateTime.now().add(
        Duration(minutes: minutes, seconds: 30),
      ),
      load: 'LSD',
      feature: feature,
      type: 'DD',
      monitored: live,
      lat: live ? 1.3 : null,
      lng: live ? 103.8 : null,
    );

class _Api extends LtaApiService {
  _Api() : super(apiKey: 'fake');

  @override
  Future<List<BusArrival>> fetchBusArrivals(
    String busStopCode, {
    String? serviceNo,
  }) async => [
    for (final no in ['961M', '173', 'NR1'])
      BusArrival(
        serviceNo: no,
        operator: 'SBST',
        nextBus: _bus(1),
        nextBus2: _bus(12, live: false),
        nextBus3: _bus(25, live: false),
      ),
  ];
}

class _Location extends LocationService {
  @override
  Future<Position> getCurrentPosition({bool request = true}) async =>
      throw const PermissionDeniedException('denied');
}

void main() {
  late Box<BusStop> stopsBox;
  late Box<Favourite> favBox;
  late Box<dynamic> meta;
  late Box<dynamic> recentBox;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('large_text');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(BusStopAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(FavouriteAdapter());
    stopsBox = await Hive.openBox<BusStop>('stops');
    favBox = await Hive.openBox<Favourite>('favs');
    meta = await Hive.openBox<dynamic>('meta');
    recentBox = await Hive.openBox<dynamic>('recent');
    await stopsBox.put(
      '44229',
      BusStop(
        busStopCode: '44229',
        roadName: 'Bukit Batok Central Avenue',
        description: 'Bukit Batok Interchange Platform B',
        latitude: 1.35,
        longitude: 103.75,
      ),
    );
    await meta.put(
      BusStopCacheService.fetchedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    final favs = FavouritesService(box: favBox);
    await favs.add(
      busStopCode: '44229',
      serviceNo: '961M',
      stopDescription: 'Bukit Batok Interchange Platform B',
    );
    await favs.rename('44229_961M', 'My very long morning bus name');
    await favs.setGroup('44229_961M', FavGroup.goingOut);
  });

  Widget wrap(Widget home) {
    final api = _Api();
    final cache = BusStopCacheService(api: api, box: stopsBox, metaBox: meta);
    final favs = FavouritesService(box: favBox);
    final location = _Location();
    return MultiProvider(
      providers: [
        Provider<AppClock>.value(value: const AppClock()),
        Provider.value(value: HintService()),
        Provider.value(value: SettingsService()),
        Provider<LtaApiService>.value(value: api),
        Provider.value(value: favs),
        Provider.value(value: cache),
        Provider<LocationService>.value(value: location),
        Provider.value(value: RecentService(box: recentBox)),
        Provider.value(
          value: SearchService(
            stops: () => cache.all,
            services: () => ['961', '961M', '961C'],
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => HomeProvider(
            api: api,
            favouritesService: favs,
            busStopCache: cache,
            locationService: location,
          ),
        ),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2.0)),
          child: child!,
        ),
        home: home,
      ),
    );
  }

  Future<void> phone(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('Home renders at textScaler 2.0 without overflow', (
    tester,
  ) async {
    await phone(tester);
    await tester.pumpWidget(wrap(const HomeScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('My very long morning bus name'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Search renders at textScaler 2.0 without overflow', (
    tester,
  ) async {
    await phone(tester);
    await tester.pumpWidget(wrap(const HomeScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '961');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Bus 961M'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'bukit');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Stop Detail renders at textScaler 2.0 without overflow', (
    tester,
  ) async {
    await phone(tester);
    await tester.pumpWidget(
      wrap(
        const StopDetailScreen(
          busStopCode: '44229',
          stopDescription: 'Bukit Batok Interchange Platform B',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.text('961M'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
