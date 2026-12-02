// App Store screenshots, drawn as golden files with fake data and no
// network. Run on the Mac (they use its fonts):
//   SCREENSHOTS=1 flutter test test/store/screenshots_test.dart --update-goldens
// Without SCREENSHOTS=1 they are skipped (CI has other fonts).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/widget_snapshot.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/screens/home_screen.dart';
import 'package:where_is_my_bus/screens/route_screen.dart';
import 'package:where_is_my_bus/screens/stop_detail_screen.dart';
import 'package:where_is_my_bus/services/android_ongoing_bridge.dart';

import 'fakes.dart';
import 'mockups.dart';

final bool _run = Platform.environment['SCREENSHOTS'] == '1';

class _Device {
  final String folder;
  final Size canvas; // logical; × dpr = the store's pixel size
  final double dpr;
  final Size screen; // the device screen drawn inside the frame
  final double captionSize;
  const _Device(
    this.folder,
    this.canvas,
    this.dpr,
    this.screen,
    this.captionSize,
  );
}

const _devices = [
  // iPhone 6.9": 1320 × 2868 px.
  _Device('ios-6.9', Size(440, 956), 3, Size(402, 874), 34),
  // iPad 13": 2064 × 2752 px.
  _Device('ipad-13', Size(1032, 1376), 2, Size(1032, 1376), 52),
];

/// Play phone screenshots: 1080 × 1920 px (9:16).
const _android = _Device(
  'android-phone',
  Size(360, 640),
  3,
  Size(360, 780),
  30,
);

/// A store frame: a caption above the device showing [screen].
class _Frame extends StatelessWidget {
  final _Device device;
  final String caption;
  final Widget screen;
  final bool appScreen;
  const _Frame(this.device, this.caption, this.screen, {this.appScreen = true});

  @override
  Widget build(BuildContext context) {
    final s = device.screen;
    final inner = MediaQuery(
      data: MediaQueryData(
        size: s,
        devicePixelRatio: device.dpr,
        padding: EdgeInsets.only(top: appScreen ? 59 : 0, bottom: 34),
        viewPadding: EdgeInsets.only(top: appScreen ? 59 : 0, bottom: 34),
      ),
      child: SizedBox.fromSize(
        size: s,
        child: Stack(
          children: [
            Positioned.fill(child: screen),
            if (appScreen)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: StatusBar(color: Colors.black),
              ),
          ],
        ),
      ),
    );
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1565C0), Color(0xFF1E88E5)],
        ),
      ),
      padding: EdgeInsets.fromLTRB(28, device.canvas.height * 0.06, 28, 0),
      child: Column(
        children: [
          Text(
            caption,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: device.captionSize,
              fontWeight: FontWeight.w700,
              height: 1.15,
            ),
          ),
          SizedBox(height: device.canvas.height * 0.04),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: FittedBox(
                fit: BoxFit.contain,
                alignment: Alignment.topCenter,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(64),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(52),
                    child: inner,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  final app = FakeApp();
  var font = 'Roboto';

  setUpAll(() async {
    if (!_run) return;
    font = await loadScreenshotFonts();
    await app.setUp();
  });

  WidgetSnapshot widgetSnapshot() {
    final favs = app.favourites.values.toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final arrivals = {for (final a in fakeArrivals()) a.serviceNo: a};
    return WidgetSnapshot.fromFavourites(
      favs,
      (Favourite f) => arrivals[f.serviceNo],
      fetchedAt: DateTime.now(),
      now: DateTime.now(),
    );
  }

  Future<void> shoot(
    WidgetTester tester,
    _Device d,
    String file,
    String caption,
    Widget screen, {
    bool appScreen = true,
    Future<void> Function(WidgetTester)? interact,
  }) async {
    // Golden files are captured at 1 px per logical pixel, so lay out at
    // the store's full pixel size and scale the frame up (vectors stay sharp).
    tester.view.physicalSize = d.canvas * d.dpr;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: font, useMaterial3: true),
        home: RepaintBoundary(
          key: key,
          child: FittedBox(
            child: SizedBox.fromSize(
              size: d.canvas,
              child: Material(
                type: MaterialType.transparency,
                child: DefaultTextStyle(
                  style: TextStyle(fontFamily: font, color: Colors.black),
                  child: _Frame(
                    d,
                    caption,
                    app.wrap(screen, fontFamily: font),
                    appScreen: appScreen,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // Decode images (the app icon) outside fake time.
    final images = find.byType(Image).evaluate().toList();
    if (images.isNotEmpty) {
      await tester.runAsync(() async {
        for (final e in images) {
          await precacheImage((e.widget as Image).image, e);
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
    }
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    if (interact != null) await interact(tester);
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      find.byKey(key),
      matchesGoldenFile('../../dev/store/screenshots/${d.folder}/$file.png'),
    );
    await tester.pumpWidget(const SizedBox());
  }

  for (final d in _devices) {
    group(d.folder, () {
      testWidgets('01 lock screen', skip: !_run, (tester) async {
        await shoot(
          tester,
          d,
          '01-lock-screen',
          'Your bus on your Lock Screen',
          const LockScreenMock(
            serviceNo: '961',
            title: 'To work · Bt Batok Int',
            big: '4:12',
            detail: 'live · estimate from 08:12',
            islandRight: '4:12',
          ),
          appScreen: false,
        );
      });

      testWidgets('02 widgets', skip: !_run, (tester) async {
        await shoot(
          tester,
          d,
          '02-widgets',
          'Widgets for your daily buses',
          HomeScreenWidgetsMock(snapshot: widgetSnapshot()),
          appScreen: false,
        );
      });

      testWidgets('03 live or scheduled', skip: !_run, (tester) async {
        await shoot(
          tester,
          d,
          '03-live-or-scheduled',
          'Live or scheduled: know which',
          const StopDetailScreen(
            busStopCode: '43009',
            stopDescription: 'Bt Batok Int',
          ),
        );
      });

      testWidgets('04 get-off alert', skip: !_run, (tester) async {
        await shoot(
          tester,
          d,
          '04-get-off-alert',
          'Get an alert before your stop',
          const LockScreenMock(
            serviceNo: '961',
            title: 'Get off at Bt Batok Int',
            big: '1',
            detail: '1 stop to Bt Batok Int',
            islandRight: '1 stop',
            notificationTitle: 'Bus 961',
            notificationBody: 'Next stop: Bt Batok Int. Get ready to get off.',
          ),
          appScreen: false,
        );
      });

      testWidgets('05 search', skip: !_run, (tester) async {
        await shoot(
          tester,
          d,
          '05-search',
          'Search any stop, road or bus',
          const HomeScreen(),
          interact: (t) async {
            await t.enterText(find.byType(TextField), 'bt batok');
            await t.pump(const Duration(milliseconds: 300));
          },
        );
      });

      testWidgets('06 route', skip: !_run, (tester) async {
        await shoot(
          tester,
          d,
          '06-route',
          'Every stop, first and last bus',
          const RouteScreen(serviceNo: '961', fromStopCode: '43009'),
        );
      });

      testWidgets('07 map', skip: !_run, (tester) async {
        await shoot(
          tester,
          d,
          '07-map',
          'See the bus on the map',
          const RouteScreen(serviceNo: '961', fromStopCode: '43009'),
          interact: (t) async {
            await t.tap(find.byTooltip('Map'));
            await t.pump(const Duration(seconds: 1));
          },
        );
      });

      testWidgets('08 free', skip: !_run, (tester) async {
        await shoot(
          tester,
          d,
          '08-free',
          'Free. No ads. No login.',
          const PromiseMock(),
        );
      });
    });
  }

  group('android-phone', () {
    final d = _android;
    // The same 08:12 the mock-ups show, so the text and the clock agree.
    final at = DateTime(2026, 12, 4, 8, 12);
    final ongoing = ongoingText({
      'serviceNo': '961',
      'title': 'To work · Bt Batok Int',
      'hasBus': true,
      'etaMs': at
          .add(const Duration(minutes: 4, seconds: 20))
          .millisecondsSinceEpoch,
      'live': true,
      'fetchedAtMs': at.millisecondsSinceEpoch,
    }, at);

    testWidgets('01 notification', skip: !_run, (tester) async {
      await shoot(
        tester,
        d,
        '01-notification',
        'Your bus in a notification',
        AndroidShadeMock(
          tileSubtitle: '961 · 4 min (just now)',
          notifications: [
            ('Bus alerts', ongoing, const ['Stop', 'Open']),
            (
              'Bus 961',
              'Your bus is about 3 min away. Open for the live time.',
              const [],
            ),
          ],
        ),
        appScreen: false,
      );
    });

    testWidgets('02 widgets', skip: !_run, (tester) async {
      await shoot(
        tester,
        d,
        '02-widgets',
        'Home-screen widgets',
        AndroidHomeWidgetsMock(snapshot: widgetSnapshot()),
        appScreen: false,
      );
    });

    testWidgets('03 live or scheduled', skip: !_run, (tester) async {
      await shoot(
        tester,
        d,
        '03-live-or-scheduled',
        'Live or scheduled: know which',
        const StopDetailScreen(
          busStopCode: '43009',
          stopDescription: 'Bt Batok Int',
        ),
      );
    });

    testWidgets('04 get-off alert', skip: !_run, (tester) async {
      await shoot(
        tester,
        d,
        '04-get-off-alert',
        'Get an alert before your stop',
        const AndroidShadeMock(
          tileSubtitle: '961 · 2 min (just now)',
          notifications: [
            ('Bus 961', 'Next stop: Bt Batok Int. Get ready to get off.', []),
            ('Get-off alert', 'Watching for your stop. Tap to open.', []),
          ],
        ),
        appScreen: false,
      );
    });

    testWidgets('05 search', skip: !_run, (tester) async {
      await shoot(
        tester,
        d,
        '05-search',
        'Search any stop, road or bus',
        const HomeScreen(),
        interact: (t) async {
          await t.enterText(find.byType(TextField), 'bt batok');
          await t.pump(const Duration(milliseconds: 300));
        },
      );
    });

    testWidgets('06 route', skip: !_run, (tester) async {
      await shoot(
        tester,
        d,
        '06-route',
        'Every stop, first and last bus',
        const RouteScreen(serviceNo: '961', fromStopCode: '43009'),
      );
    });

    testWidgets('07 map', skip: !_run, (tester) async {
      await shoot(
        tester,
        d,
        '07-map',
        'See the bus on the map',
        const RouteScreen(serviceNo: '961', fromStopCode: '43009'),
        interact: (t) async {
          await t.tap(find.byTooltip('Map'));
          await t.pump(const Duration(seconds: 1));
        },
      );
    });

    testWidgets('08 free', skip: !_run, (tester) async {
      await shoot(
        tester,
        d,
        '08-free',
        'Free. No ads. No login.',
        const PromiseMock(),
      );
    });
  });

  testWidgets('android feature graphic', skip: !_run, (tester) async {
    tester.view.physicalSize = const Size(1024, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: key,
          child: Material(
            type: MaterialType.transparency,
            child: DefaultTextStyle(
              style: TextStyle(fontFamily: font),
              child: const FeatureGraphicMock(),
            ),
          ),
        ),
      ),
    );
    final images = find.byType(Image).evaluate().toList();
    await tester.runAsync(() async {
      for (final e in images) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pump();
    await expectLater(
      find.byKey(key),
      matchesGoldenFile(
        '../../dev/store/screenshots/android-feature-1024x500.png',
      ),
    );
  });
}
