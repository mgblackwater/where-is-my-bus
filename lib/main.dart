import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'alerts/alert_task.dart';
import 'app.dart';
import 'core/app_clock.dart';
import 'core/constants.dart';
import 'models/bus_service.dart';
import 'models/bus_stop.dart';
import 'models/favourite.dart';
import 'providers/home_provider.dart';
import 'services/bus_stop_cache_service.dart';
import 'services/favourites_service.dart';
import 'services/hint_service.dart';
import 'services/location_service.dart';
import 'services/lta_api_service.dart';
import 'services/recent_service.dart';
import 'services/review_prompt_service.dart';
import 'services/route_repository.dart';
import 'services/search_service.dart';
import 'services/settings_service.dart';
import 'services/tile_config.dart';
import 'services/widget_service.dart';
import 'services/arrival_alert_service.dart';
import 'services/alight_alert_service.dart';
import 'services/android_ongoing_bridge.dart';
import 'services/android_shortcuts.dart';
import 'services/background_refresh.dart';
import 'services/location_session.dart';
import 'services/live_activity_bridge.dart';
import 'services/reminder_scheduler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  Hive.registerAdapter(BusStopAdapter());
  Hive.registerAdapter(FavouriteAdapter());
  RouteRepository.registerAdapters();

  final busStopsBox = await Hive.openBox<BusStop>('bus_stops');
  final favouritesBox = await Hive.openBox<Favourite>('favourites');
  final metaBox = await Hive.openBox<dynamic>('meta');
  final routesBox = await Hive.openBox<dynamic>('routes');
  final servicesBox = await Hive.openBox<BusService>('services');
  final recentBox = await Hive.openBox<dynamic>('recent');

  // Pass API key via --dart-define=LTA_API_KEY=your_key
  const apiKey = String.fromEnvironment('LTA_API_KEY', defaultValue: '');
  final api = LtaApiService(apiKey: apiKey);
  final busStopCache = BusStopCacheService(
    api: api,
    box: busStopsBox,
    metaBox: metaBox,
  );
  final routeRepository = RouteRepository(
    api: api,
    routesBox: routesBox,
    servicesBox: servicesBox,
    metaBox: metaBox,
  );
  final favouritesService = FavouritesService(
    box: favouritesBox,
    settingsBox: metaBox,
  );
  final locationService = LocationService();
  final settings = SettingsService(box: metaBox);
  final widgetBridge = HomeWidgetPackageBridge();
  await widgetBridge.init().catchError((Object _) => null);
  final widgetService = WidgetService(widgetBridge, apiKey: apiKey);
  // iOS: Live Activities. Android: one ongoing foreground-service
  // notification that also wakes the app every 20 s (Task 19).
  final androidOngoing = Platform.isAndroid
      ? AndroidOngoingBridge(FlutterForegroundController())
      : null;
  final LiveActivityBridge liveActivities =
      androidOngoing ?? LiveActivitiesPluginBridge();
  final reminders = LocalNotificationsScheduler();
  final alerts = ArrivalAlertService(
    activities: liveActivities,
    reminders: reminders,
    fetch: (stop, service) => api.fetchBusArrivals(stop, serviceNo: service),
  );
  final background = BackgroundRefresh()..attach(alerts.refreshAll);
  final alight = AlightAlertService(
    session: GeolocatorLocationSession(),
    reminders: reminders,
    // On Android, geolocator's own location service shows the notification.
    activities: androidOngoing == null ? liveActivities : null,
    routeOf: routeRepository.route,
    stopOf: busStopCache.getStop,
    // A running get-off session is free background time for arrival alerts.
    onBackgroundTime: alerts.refreshAll,
  );
  if (androidOngoing != null) {
    FlutterForegroundTask.initCommunicationPort();
    FlutterForegroundTask.addTaskDataCallback((Object data) {
      if (data == AlertTask.tickMessage) {
        alerts.refreshAll().then((_) => androidOngoing.refresh());
      } else if (data == AlertTask.stopMessage) {
        alerts.stopAll();
        alight.stop();
      }
    });
  }
  alerts.active.listen((list) => background.setEnabled(list.isNotEmpty));
  final reviewPrompt = ReviewPromptService(
    requester: const InAppReviewRequester(appStoreId: kAppStoreId),
    version: () async => (await PackageInfo.fromPlatform()).version,
    store: ReviewStore(box: metaBox),
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<AppClock>.value(value: const AppClock()),
        Provider.value(value: HintService(box: metaBox)),
        Provider.value(value: settings),
        Provider.value(value: TileConfig.oneMap()),
        Provider<HomeWidgetBridge>.value(value: widgetBridge),
        Provider.value(value: widgetService),
        Provider.value(value: alerts),
        Provider.value(value: alight),
        Provider.value(value: AndroidShortcuts(MethodShortcutChannel())),
        Provider.value(value: api),
        Provider.value(value: favouritesService),
        Provider.value(value: busStopCache),
        Provider.value(value: locationService),
        Provider.value(value: routeRepository),
        Provider.value(value: RecentService(box: recentBox)),
        Provider.value(
          value: SearchService(
            stops: () => busStopCache.all,
            services: routeRepository.allServiceNos,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => HomeProvider(
            api: api,
            favouritesService: favouritesService,
            busStopCache: busStopCache,
            locationService: locationService,
            routeRepository: routeRepository,
            settings: settings,
            reviewPrompt: reviewPrompt,
            widgetService: widgetService,
          ),
        ),
      ],
      child: const WhereIsMyBusApp(),
    ),
  );
}
