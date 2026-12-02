import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/core/platform_features.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/screens/about_screen.dart';
import 'package:where_is_my_bus/screens/onboarding_screen.dart';
import 'package:where_is_my_bus/screens/settings_screen.dart';
import 'package:where_is_my_bus/services/favourites_service.dart';
import 'package:where_is_my_bus/services/location_service.dart';
import 'package:where_is_my_bus/services/settings_service.dart';
import 'package:where_is_my_bus/services/widget_service.dart';

import '../services/widget_service_test.dart' show FakeBridge;

void main() {
  late Box<Favourite> favBox;

  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('settings');
    Hive.init(dir.path);
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(FavouriteAdapter());
    favBox = await Hive.openBox<Favourite>('favs');
    final favs = FavouritesService(box: favBox);
    await favs.add(
      busStopCode: '44229',
      serviceNo: '961',
      stopDescription: 'Bt Batok Int',
    );
    await favs.add(
      busStopCode: '01112',
      serviceNo: '7',
      stopDescription: 'Opp Bugis Stn',
    );
    PackageInfo.setMockInitialValues(
      appName: 'x',
      packageName: 'x',
      version: '2.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  tearDown(() => PlatformFeatures.debugOverride = null);

  Widget app(FakeBridge bridge) => MultiProvider(
    providers: [
      Provider.value(value: FavouritesService(box: favBox)),
      Provider.value(value: WidgetService(bridge, apiKey: 'k')),
      Provider.value(value: SettingsService()),
      Provider.value(value: LocationService()),
    ],
    child: const MaterialApp(home: SettingsScreen()),
  );

  testWidgets('Control Center bus saves the chosen favourite', (tester) async {
    PlatformFeatures.debugOverride = const PlatformFeatures(siri: true);
    final bridge = FakeBridge();
    await tester.pumpWidget(app(bridge));

    await tester.tap(find.text('Control Center bus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('7 · Opp Bugis Stn'));
    await tester.pumpAndSettle();

    expect(bridge.saved[WidgetService.controlFavouriteKey], '01112_7');
    expect(bridge.updates, 1);
    expect(find.textContaining('opens 7 at Opp Bugis Stn'), findsOneWidget);
    expect(find.text('Siri & Shortcuts'), findsOneWidget);
  });

  testWidgets('settings saves tile favourite', (tester) async {
    PlatformFeatures.debugOverride = const PlatformFeatures(qsTile: true);
    final bridge = FakeBridge();
    await tester.pumpWidget(app(bridge));

    expect(find.text('Control Center bus'), findsNothing);
    await tester.tap(find.text('Quick-settings tile bus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('961 · Bt Batok Int'));
    await tester.pumpAndSettle();

    expect(bridge.saved[WidgetService.controlFavouriteKey], '44229_961');
    expect(find.textContaining('The tile shows 961'), findsOneWidget);
    expect(find.text('Siri & Shortcuts'), findsNothing);
  });

  testWidgets('without Siri features, only welcome and About show', (
    tester,
  ) async {
    PlatformFeatures.debugOverride = const PlatformFeatures();
    await tester.pumpWidget(app(FakeBridge()));
    expect(find.text('Control Center bus'), findsNothing);
    expect(find.text('Siri & Shortcuts'), findsNothing);

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.byType(AboutScreen), findsOneWidget);
  });

  testWidgets('the welcome screens can be shown again', (tester) async {
    await tester.pumpWidget(app(FakeBridge()));
    await tester.tap(find.text('Show the welcome screens again'));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await tester.tap(find.text('Search instead'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });
}
