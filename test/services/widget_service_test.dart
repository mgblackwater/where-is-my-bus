import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/core/app_clock.dart';
import 'package:where_is_my_bus/core/widget_snapshot.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/providers/home_provider.dart';
import 'package:where_is_my_bus/screens/stop_detail_screen.dart';
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/deep_link.dart';
import 'package:where_is_my_bus/services/favourites_service.dart';
import 'package:where_is_my_bus/services/hint_service.dart';
import 'package:where_is_my_bus/services/location_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'package:where_is_my_bus/services/widget_service.dart';

class FakeBridge implements HomeWidgetBridge {
  final Map<String, Object?> saved = {};
  int updates = 0;
  final clicks = StreamController<Uri?>.broadcast();
  Uri? initial;

  @override
  Future<void> save(String key, Object? value) async => saved[key] = value;

  @override
  Future<void> update() async => updates++;

  @override
  Stream<Uri?> get widgetClicked => clicks.stream;

  @override
  Future<Uri?> initialUri() async => initial;
}

class _Api extends LtaApiService {
  bool fail = false;
  _Api() : super(apiKey: 'fake');

  @override
  Future<List<BusArrival>> fetchBusArrivals(
    String busStopCode, {
    String? serviceNo,
  }) async {
    if (fail) throw Exception('down');
    return [
      BusArrival(
        serviceNo: '961',
        operator: 'SMRT',
        nextBus: ArrivalInfo(
          estimatedArrival: DateTime.now().add(const Duration(minutes: 4)),
          load: 'SEA',
          feature: '',
          type: 'SD',
        ),
      ),
    ];
  }
}

class _Location extends LocationService {
  @override
  Future<Position> getCurrentPosition({bool request = true}) async =>
      throw const PermissionDeniedException('denied');
}

void main() {
  late Box<Favourite> favBox;
  late Box<BusStop> stopsBox;
  late Box<dynamic> meta;
  var n = 0;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('widget_service');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(BusStopAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(FavouriteAdapter());
    n++;
    favBox = await Hive.openBox<Favourite>('favs_$n');
    stopsBox = await Hive.openBox<BusStop>('stops_$n');
    meta = await Hive.openBox<dynamic>('meta_$n');
  });

  test('publish writes the snapshot and reloads the widget', () async {
    final bridge = FakeBridge();
    final service = WidgetService(bridge, apiKey: 'k');
    await service.publish(
      WidgetSnapshot(fetchedAt: DateTime(2026, 12, 4, 8), rows: const []),
    );
    expect(bridge.saved[WidgetService.snapshotKey], isA<String>());
    expect(bridge.updates, 1);
  });

  test('publishConfig writes the key and the favourites list', () async {
    final bridge = FakeBridge();
    final service = WidgetService(bridge, apiKey: 'k');
    await service.publishConfig(
      apiKey: 'secret',
      favs: [
        Favourite(
          busStopCode: '44229',
          serviceNo: '961',
          stopDescription: 'Bt Batok Int',
          sortOrder: 0,
          customName: 'Home',
        ),
      ],
    );
    expect(bridge.saved[WidgetService.apiKeyKey], 'secret');
    final favs = jsonDecode(
      bridge.saved[WidgetService.favouritesKey] as String,
    );
    expect(favs, [
      {'busStopCode': '44229', 'serviceNo': '961', 'title': 'Home'},
    ]);
  });

  test(
    'publish called after each favourites refresh and on favourites change',
    () async {
      final bridge = FakeBridge();
      final widgets = WidgetService(bridge, apiKey: 'k');
      final api = _Api();
      final favs = FavouritesService(box: favBox, settingsBox: meta);
      await favs.add(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Int',
      );
      final provider = HomeProvider(
        api: api,
        favouritesService: favs,
        busStopCache: BusStopCacheService(api: api, box: stopsBox),
        locationService: _Location(),
        widgetService: widgets,
      );

      await provider.refreshFavouriteArrivals();
      expect(bridge.updates, 1);
      final snap = WidgetSnapshot.fromJson(
        bridge.saved[WidgetService.snapshotKey] as String,
      );
      expect(snap.rows.single.minutes.first, isNotNull);
      expect(bridge.saved[WidgetService.apiKeyKey], 'k');

      // A failed refresh does not publish (the widget keeps its own age).
      api.fail = true;
      await provider.refreshFavouriteArrivals();
      expect(bridge.updates, 1);

      await provider.renameFavourite(favs.all.single, 'Home');
      expect(bridge.updates, 2);
      final renamed = WidgetSnapshot.fromJson(
        bridge.saved[WidgetService.snapshotKey] as String,
      );
      expect(renamed.rows.single.title, 'Home');

      await provider.removeFavourite(favs.all.single);
      expect(bridge.updates, 3);
      expect(
        WidgetSnapshot.fromJson(
          bridge.saved[WidgetService.snapshotKey] as String,
        ).rows,
        isEmpty,
      );
      provider.dispose();
    },
  );

  test('alertFromUri', () {
    expect(
      alertFromUri(Uri.parse('whereismybus://alert/44229/961?homeWidget')),
      ('44229', '961'),
    );
    expect(alertFromUri(Uri.parse('whereismybus://alert/44229')), isNull);
    expect(alertFromUri(Uri.parse('whereismybus://stop/44229')), isNull);
  });

  test('stopCodeFromUri', () {
    expect(stopCodeFromUri(Uri.parse('whereismybus://stop/44229')), '44229');
    expect(
      stopCodeFromUri(Uri.parse('whereismybus://stop/44229?homeWidget')),
      '44229',
    );
    expect(stopCodeFromUri(Uri.parse('whereismybus://stop/')), isNull);
    expect(stopCodeFromUri(Uri.parse('https://example.com/stop/1')), isNull);
    expect(stopCodeFromUri(null), isNull);
  });

  testWidgets('deep link opens Stop Detail', (tester) async {
    final bridge = FakeBridge();
    final api = _Api();
    final cache = BusStopCacheService(api: api, box: stopsBox);
    await tester.runAsync(
      () => stopsBox.put(
        '44229',
        BusStop(
          busStopCode: '44229',
          description: 'Bt Batok Int',
          latitude: 1.35,
          longitude: 103.75,
        ),
      ),
    );
    final favs = FavouritesService(box: favBox);
    final navKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AppClock>.value(value: const AppClock()),
          Provider.value(value: HintService()),
          Provider<LtaApiService>.value(value: api),
          Provider.value(value: favs),
          Provider.value(value: cache),
          Provider<HomeWidgetBridge>.value(value: bridge),
        ],
        child: MaterialApp(
          navigatorKey: navKey,
          home: DeepLinkListener(
            navigatorKey: navKey,
            child: const Text('HOME'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(StopDetailScreen), findsNothing);

    bridge.clicks.add(Uri.parse('whereismybus://stop/44229?homeWidget'));
    // One frame to push, then let the page transition finish.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(StopDetailScreen), findsOneWidget);
    expect(find.text('Bt Batok Int'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
