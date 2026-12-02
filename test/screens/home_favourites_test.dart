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
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/favourites_service.dart';
import 'package:where_is_my_bus/services/hint_service.dart';
import 'package:where_is_my_bus/services/location_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'package:where_is_my_bus/services/recent_service.dart';
import 'package:where_is_my_bus/services/search_service.dart';

class _FakeApi extends LtaApiService {
  _FakeApi() : super(apiKey: 'fake');

  @override
  Future<List<BusArrival>> fetchBusArrivals(
    String busStopCode, {
    String? serviceNo,
  }) async => [];
}

class _DeniedLocation extends LocationService {
  @override
  Future<Position> getCurrentPosition({bool request = true}) async =>
      throw const PermissionDeniedException('denied');
}

void main() {
  late Box<BusStop> stopsBox;
  late Box<Favourite> favBox;
  late Box<dynamic> meta;
  late Box<dynamic> recentBox;
  var n = 0;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('home_favs');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(BusStopAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(FavouriteAdapter());
    n++;
    stopsBox = await Hive.openBox<BusStop>('stops_$n');
    favBox = await Hive.openBox<Favourite>('favs_$n');
    meta = await Hive.openBox<dynamic>('meta_$n');
    recentBox = await Hive.openBox<dynamic>('recent_$n');
    await stopsBox.put(
      '44229',
      BusStop(
        busStopCode: '44229',
        description: 'Bt Batok Int',
        latitude: 1.35,
        longitude: 103.75,
      ),
    );
    await meta.put(
      BusStopCacheService.fetchedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    final favs = FavouritesService(box: favBox, settingsBox: meta);
    await favs.add(
      busStopCode: '44229',
      serviceNo: '961',
      stopDescription: 'Bt Batok Int',
    );
    await favs.add(
      busStopCode: '44221',
      serviceNo: '173',
      stopDescription: 'Opp Blk 123',
    );
  });

  /// Hive writes need real IO; let them finish, then rebuild. A few rounds,
  /// because a loaded machine (verify runs tests in parallel) can be slow.
  Future<void> settleIo(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> pumpHome(WidgetTester tester) async {
    final api = _FakeApi();
    final cache = BusStopCacheService(api: api, box: stopsBox, metaBox: meta);
    final favs = FavouritesService(box: favBox, settingsBox: meta);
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
          Provider.value(value: RecentService(box: recentBox)),
          Provider.value(
            value: SearchService(stops: () => cache.all, services: () => []),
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
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  }

  testWidgets('long-press opens Rename · Group · Remove; rename shows', (
    tester,
  ) async {
    await pumpHome(tester);

    await tester.longPress(find.text('Bt Batok Int'));
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Going out'), findsOneWidget);
    expect(find.text('Coming back'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);

    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Home stop');
    await tester.tap(find.text('Save'));
    await settleIo(tester);

    expect(find.text('Home stop'), findsOneWidget);
    // The stop name still shows under the custom name.
    expect(find.text('Bt Batok Int'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('group label shows after choosing a group', (tester) async {
    await pumpHome(tester);

    await tester.longPress(find.text('Opp Blk 123'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coming back'));
    await settleIo(tester);

    expect(find.text('Coming back'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Edit shows drag handles, Done hides them', (tester) async {
    await pumpHome(tester);

    expect(find.byIcon(Icons.drag_handle), findsNothing);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_handle), findsNWidgets(2));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.drag_handle), findsNothing);
    await unmount(tester);
  });

  testWidgets('Remove deletes the favourite', (tester) async {
    await pumpHome(tester);

    await tester.longPress(find.text('Opp Blk 123'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await settleIo(tester);

    expect(find.text('Opp Blk 123'), findsNothing);
    expect(find.text('Bt Batok Int'), findsOneWidget);
    await unmount(tester);
  });
}
