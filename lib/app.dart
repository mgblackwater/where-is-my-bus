import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quick_actions/quick_actions.dart';
import 'core/theme.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/stop_detail_screen.dart';
import 'models/favourite.dart';
import 'services/deep_link.dart';
import 'services/favourites_service.dart';

/// The home-screen quick action title for a favourite.
String quickActionTitle(Favourite f) => '${f.serviceNo} @ ${f.displayName}';

class WhereIsMyBusApp extends StatefulWidget {
  const WhereIsMyBusApp({super.key});

  @override
  State<WhereIsMyBusApp> createState() => _WhereIsMyBusAppState();
}

class _WhereIsMyBusAppState extends State<WhereIsMyBusApp>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final QuickActions _quickActions = const QuickActions();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupQuickActions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _updateQuickActionItems();
    }
  }

  void _setupQuickActions() {
    _quickActions.initialize((type) {
      // type format: "busStopCode_serviceNo"
      final parts = type.split('_');
      if (parts.length >= 2) {
        final busStopCode = parts[0];
        final serviceNo = parts.sublist(1).join('_');
        final favs = context.read<FavouritesService>();
        final fav = favs.all
            .where(
              (f) => f.busStopCode == busStopCode && f.serviceNo == serviceNo,
            )
            .firstOrNull;
        final description = fav?.stopDescription ?? busStopCode;
        _navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => StopDetailScreen(
              busStopCode: busStopCode,
              stopDescription: description,
            ),
          ),
        );
      }
    });
    _updateQuickActionItems();
  }

  void _updateQuickActionItems() {
    final favs = context.read<FavouritesService>().topFavourites(4);
    _quickActions.setShortcutItems(
      favs
          .map(
            (f) => ShortcutItem(
              type: '${f.busStopCode}_${f.serviceNo}',
              localizedTitle: quickActionTitle(f),
              icon: 'bus_icon',
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        // Material You on Android 12+; the seed colours everywhere else.
        final useDynamic = defaultTargetPlatform == TargetPlatform.android;
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Where Is My Bus SG',
          theme: buildTheme(
            Brightness.light,
            dynamicScheme: useDynamic ? lightDynamic?.harmonized() : null,
          ),
          darkTheme: buildTheme(
            Brightness.dark,
            dynamicScheme: useDynamic ? darkDynamic?.harmonized() : null,
          ),
          themeMode: ThemeMode.system,
          // Widget taps and links share the quick-actions navigator.
          home: DeepLinkListener(
            navigatorKey: _navigatorKey,
            child: const OnboardingGate(child: HomeScreen()),
          ),
        );
      },
    );
  }
}
