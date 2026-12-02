import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/core/platform_features.dart';
import 'package:where_is_my_bus/screens/onboarding_screen.dart';
import 'package:where_is_my_bus/services/location_service.dart';
import 'package:where_is_my_bus/services/settings_service.dart';

class _RecordingLocation extends LocationService {
  int prompts = 0;

  @override
  Future<bool> requestPermission() async {
    prompts++;
    return true;
  }

  @override
  Future<Position> getCurrentPosition({bool request = true}) async {
    if (request) prompts++;
    throw const PermissionDeniedException('denied');
  }
}

void main() {
  late SettingsService settings;
  late _RecordingLocation location;

  setUp(() {
    settings = SettingsService();
    location = _RecordingLocation();
  });

  tearDown(() => PlatformFeatures.debugOverride = null);

  Widget app() => MultiProvider(
    providers: [
      Provider.value(value: settings),
      Provider<LocationService>.value(value: location),
    ],
    child: const MaterialApp(home: OnboardingGate(child: Text('HOME'))),
  );

  testWidgets('onboarding shows once, then Home', (tester) async {
    await tester.pumpWidget(app());
    expect(find.text('Find your stop'), findsOneWidget);
    expect(find.textContaining('♡'), findsOneWidget);
    expect(find.textContaining('"sched"'), findsOneWidget);
    expect(find.text('HOME'), findsNothing);

    await tester.tap(find.text('Use my location'));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(location.prompts, 1);
    expect(settings.onboardingDone, isTrue);
    expect(settings.locationPromptAllowed, isTrue);

    // A fresh start goes straight to Home.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('Find your stop'), findsNothing);
  });

  testWidgets('"Search instead" skips the location prompt', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Search instead'));
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
    expect(location.prompts, 0);
    expect(settings.locationPromptAllowed, isFalse);
  });

  testWidgets('widget card shows only where widgets have shipped', (
    tester,
  ) async {
    PlatformFeatures.debugOverride = const PlatformFeatures(widget: false);
    await tester.pumpWidget(app());
    expect(find.textContaining('widget'), findsNothing);

    PlatformFeatures.debugOverride = const PlatformFeatures(widget: true);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app());
    expect(find.textContaining('widget'), findsWidgets);
  });
}
