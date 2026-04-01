import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'models/bus_stop.dart';
import 'models/favourite.dart';
import 'providers/home_provider.dart';
import 'services/bus_stop_cache_service.dart';
import 'services/favourites_service.dart';
import 'services/location_service.dart';
import 'services/lta_api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  Hive.registerAdapter(BusStopAdapter());
  Hive.registerAdapter(FavouriteAdapter());

  final busStopsBox = await Hive.openBox<BusStop>('bus_stops');
  final favouritesBox = await Hive.openBox<Favourite>('favourites');

  // Pass API key via --dart-define=LTA_API_KEY=your_key
  const apiKey = String.fromEnvironment('LTA_API_KEY', defaultValue: '');
  final api = LtaApiService(apiKey: apiKey);
  final busStopCache = BusStopCacheService(api: api, box: busStopsBox);
  final favouritesService = FavouritesService(box: favouritesBox);
  final locationService = LocationService();

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: api),
        Provider.value(value: favouritesService),
        Provider.value(value: busStopCache),
        Provider.value(value: locationService),
        ChangeNotifierProvider(
          create: (_) => HomeProvider(
            api: api,
            favouritesService: favouritesService,
            busStopCache: busStopCache,
            locationService: locationService,
          ),
        ),
      ],
      child: const WhereIsMyBusApp(),
    ),
  );
}
