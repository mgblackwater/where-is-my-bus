// Fake data and app setup for the store screenshots. No network, no real
// location, no real key: every stop, time and position here is made up
// (stop names are real Singapore places, as any bus app shows).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/core/app_clock.dart';
import 'package:where_is_my_bus/core/theme.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/models/bus_route_stop.dart';
import 'package:where_is_my_bus/models/bus_service.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/providers/home_provider.dart';
import 'package:where_is_my_bus/services/bus_stop_cache_service.dart';
import 'package:where_is_my_bus/services/favourites_service.dart';
import 'package:where_is_my_bus/services/hint_service.dart';
import 'package:where_is_my_bus/services/location_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'package:where_is_my_bus/services/recent_service.dart';
import 'package:where_is_my_bus/services/route_repository.dart';
import 'package:where_is_my_bus/services/search_service.dart';
import 'package:where_is_my_bus/services/settings_service.dart';
import 'package:where_is_my_bus/services/tile_config.dart';

/// A fake position near Bukit Batok Interchange (not anyone's location).
const double kFakeLat = 1.3497;
const double kFakeLng = 103.7496;

ArrivalInfo fakeBus(
  int minutes, {
  bool live = true,
  String load = 'SEA',
  String feature = 'WAB',
  String type = 'SD',
  double? lat,
  double? lng,
}) => ArrivalInfo(
  estimatedArrival: DateTime.now().add(Duration(minutes: minutes, seconds: 30)),
  load: load,
  feature: feature,
  type: type,
  monitored: live,
  lat: live ? (lat ?? 1.3480) : null,
  lng: live ? (lng ?? 103.7470) : null,
);

final fakeStops = <BusStop>[
  BusStop(
    busStopCode: '43009',
    roadName: 'Bt Batok Ctrl',
    description: 'Bt Batok Int',
    latitude: 1.3500,
    longitude: 103.7497,
  ),
  BusStop(
    busStopCode: '43011',
    roadName: 'Bt Batok Ctrl',
    description: 'Opp Bt Batok Int',
    latitude: 1.3493,
    longitude: 103.7505,
  ),
  BusStop(
    busStopCode: '43191',
    roadName: 'Bt Batok East Ave 3',
    description: 'Blk 230',
    latitude: 1.3471,
    longitude: 103.7533,
  ),
  BusStop(
    busStopCode: '43201',
    roadName: 'Bt Batok East Ave 3',
    description: 'Bt Batok Stn',
    latitude: 1.3487,
    longitude: 103.7493,
  ),
  BusStop(
    busStopCode: '43271',
    roadName: 'Bt Batok West Ave 6',
    description: 'Opp Blk 123',
    latitude: 1.3510,
    longitude: 103.7420,
  ),
  BusStop(
    busStopCode: '43491',
    roadName: 'Bt Batok West Ave 6',
    description: 'Bt Batok West Stn',
    latitude: 1.3540,
    longitude: 103.7380,
  ),
  BusStop(
    busStopCode: '44009',
    roadName: 'Choa Chu Kang Ave 4',
    description: 'Choa Chu Kang Int',
    latitude: 1.3851,
    longitude: 103.7449,
  ),
  BusStop(
    busStopCode: '43029',
    roadName: 'Bt Batok Rd',
    description: 'Bt Batok Driving Ctr',
    latitude: 1.3610,
    longitude: 103.7520,
  ),
];

BusRouteStop _rs(String svc, int seq, String code, {String last = '2335'}) =>
    BusRouteStop(
      serviceNo: svc,
      operator: 'SMRT',
      direction: 1,
      stopSequence: seq,
      busStopCode: code,
      distanceKm: seq * 0.6,
      wdFirst: '0530',
      wdLast: last,
      satFirst: '0545',
      satLast: last,
      sunFirst: '0600',
      sunLast: '0010',
    );

final fakeRoute961 = [
  _rs('961', 1, '44009'),
  _rs('961', 2, '43029'),
  _rs('961', 3, '43491'),
  _rs('961', 4, '43271'),
  _rs('961', 5, '43009'),
  _rs('961', 6, '43201'),
  _rs('961', 7, '43191'),
];

List<BusArrival> fakeArrivals() => [
  BusArrival(
    serviceNo: '61',
    operator: 'SBST',
    nextBus: fakeBus(2),
    nextBus2: fakeBus(11),
    nextBus3: fakeBus(19, live: false),
  ),
  BusArrival(
    serviceNo: '173',
    operator: 'SBST',
    nextBus: fakeBus(0, load: 'SDA', type: 'DD'),
    nextBus2: fakeBus(8, live: false),
    nextBus3: fakeBus(16, live: false),
  ),
  BusArrival(
    serviceNo: '961',
    operator: 'SMRT',
    nextBus: fakeBus(4, type: 'DD', lat: 1.3528, lng: 103.7398),
    nextBus2: fakeBus(12, live: false, load: 'SDA'),
    nextBus3: fakeBus(21, lat: 1.3780, lng: 103.7470),
  ),
  BusArrival(
    serviceNo: '985',
    operator: 'SMRT',
    nextBus: fakeBus(6, feature: ''),
    nextBus2: fakeBus(17),
    nextBus3: fakeBus(29, live: false),
  ),
  BusArrival(
    serviceNo: '66',
    operator: 'SBST',
    nextBus: fakeBus(9, load: 'LSD', type: 'BD'),
    nextBus2: fakeBus(23, live: false),
  ),
];

class FakeApi extends LtaApiService {
  FakeApi() : super(apiKey: 'screenshots-no-key');

  @override
  Future<List<BusArrival>> fetchBusArrivals(
    String busStopCode, {
    String? serviceNo,
  }) async {
    final all = fakeArrivals();
    return serviceNo == null
        ? all
        : all.where((a) => a.serviceNo == serviceNo).toList();
  }

  @override
  Future<List<BusStop>> fetchAllBusStops() async => fakeStops;
  @override
  Future<List<BusRouteStop>> fetchAllBusRoutes() async => fakeRoute961;
  @override
  Future<List<BusService>> fetchAllBusServices() async => [];
}

class FakeLocation extends LocationService {
  @override
  Future<Position> getCurrentPosition({bool request = true}) async => Position(
    latitude: kFakeLat,
    longitude: kFakeLng,
    timestamp: DateTime.now(),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

/// Loads real fonts (tests draw text as boxes otherwise): Apple's SF on a
/// Mac, else Roboto from Flutter's cache, plus Material Icons.
Future<String> loadScreenshotFonts() async {
  final engine = File(Platform.resolvedExecutable).parent;
  Directory dir = engine;
  while (!dir.path.endsWith('bin/cache') && dir.parent.path != dir.path) {
    dir = dir.parent;
  }
  final material = '${dir.path}/artifacts/material_fonts';

  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      if (File(f).existsSync()) {
        loader.addFont(
          Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
        );
      }
    }
    await loader.load();
  }

  await load('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
  const sf = '/System/Library/Fonts/SFNS.ttf';
  if (File(sf).existsSync()) {
    await load('SF', [sf]);
    // Styles that name no family fall back to "Roboto" in tests.
    await load('Roboto', [sf]);
    return 'SF';
  }
  await load('Roboto', [
    '$material/Roboto-Regular.ttf',
    '$material/Roboto-Medium.ttf',
    '$material/Roboto-Bold.ttf',
  ]);
  return 'Roboto';
}

/// Hive boxes and services filled with the fake data.
class FakeApp {
  late Box<BusStop> stops;
  late Box<Favourite> favourites;
  late Box<dynamic> meta;
  late Box<dynamic> recent;
  late Box<dynamic> routesBox;
  late Box<BusService> services;
  late RouteRepository routes;

  Future<void> setUp() async {
    final dir = await Directory.systemTemp.createTemp('screenshots');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(BusStopAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(FavouriteAdapter());
    RouteRepository.registerAdapters();
    stops = await Hive.openBox<BusStop>('stops');
    favourites = await Hive.openBox<Favourite>('favs');
    meta = await Hive.openBox<dynamic>('meta');
    recent = await Hive.openBox<dynamic>('recent');
    routesBox = await Hive.openBox<dynamic>('routes');
    services = await Hive.openBox<BusService>('services');
    await stops.putAll({for (final s in fakeStops) s.busStopCode: s});
    final now = DateTime.now().millisecondsSinceEpoch;
    await meta.put(BusStopCacheService.fetchedAtKey, now);
    await meta.put(RouteRepository.fetchedAtKey, now);
    await meta.put(FavouritesService.groupingKey, false);
    await routesBox.put('961|1', fakeRoute961);
    await services.put(
      '961|1',
      const BusService(
        serviceNo: '961',
        operator: 'SMRT',
        category: 'TRUNK',
        direction: 1,
        originCode: '44009',
        destinationCode: '43191',
      ),
    );
    final favs = FavouritesService(box: favourites, settingsBox: meta);
    await favs.add(
      busStopCode: '43009',
      serviceNo: '961',
      stopDescription: 'Bt Batok Int',
    );
    await favs.add(
      busStopCode: '43009',
      serviceNo: '173',
      stopDescription: 'Bt Batok Int',
    );
    await favs.add(
      busStopCode: '43009',
      serviceNo: '61',
      stopDescription: 'Bt Batok Int',
    );
    await favs.rename('43009_961', 'To work');
    await favs.setGroup('43009_961', FavGroup.goingOut);
    await RecentService(box: recent).add('43009');
    routes = RouteRepository(
      api: FakeApi(),
      routesBox: routesBox,
      servicesBox: services,
      metaBox: meta,
    );
    await routes.load();
  }

  Widget wrap(
    Widget home, {
    required String fontFamily,
    Brightness brightness = Brightness.light,
  }) {
    final api = FakeApi();
    final cache = BusStopCacheService(api: api, box: stops, metaBox: meta);
    final favs = FavouritesService(box: favourites, settingsBox: meta);
    final location = FakeLocation();
    final theme = buildTheme(brightness);
    return MultiProvider(
      providers: [
        Provider<AppClock>.value(value: const AppClock()),
        Provider.value(value: HintService()..markShown(HintService.schedHint)),
        Provider.value(value: SettingsService()),
        Provider<LtaApiService>.value(value: api),
        Provider.value(value: favs),
        Provider.value(value: cache),
        Provider<LocationService>.value(value: location),
        Provider.value(value: routes),
        Provider.value(value: RecentService(box: recent)),
        Provider.value(value: TileConfig.offline()),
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
      child: Theme(
        data: theme.copyWith(
          textTheme: theme.textTheme.apply(fontFamily: fontFamily),
        ),
        child: DefaultTextStyle(
          style: TextStyle(
            fontFamily: fontFamily,
            color: theme.colorScheme.onSurface,
          ),
          child: home,
        ),
      ),
    );
  }
}
