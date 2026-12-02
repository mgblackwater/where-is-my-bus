import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/core/app_clock.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/screens/stop_detail_screen.dart';
import 'package:where_is_my_bus/services/favourites_service.dart';
import 'package:where_is_my_bus/services/hint_service.dart';
import 'package:where_is_my_bus/services/lta_api_service.dart';
import 'package:where_is_my_bus/widgets/arrival_time_text.dart';
import 'package:where_is_my_bus/widgets/why_wrong_sheet.dart';

class _FakeClock extends AppClock {
  DateTime t;
  _FakeClock(this.t);

  @override
  DateTime now() => t;
}

class _FlakyApi extends LtaApiService {
  bool fail = false;
  bool scheduled = false;
  _FlakyApi() : super(apiKey: 'fake');

  @override
  Future<List<BusArrival>> fetchBusArrivals(
    String busStopCode, {
    String? serviceNo,
  }) async {
    if (fail) throw Exception('LTA down');
    return [
      BusArrival(
        serviceNo: '961',
        operator: 'SMRT',
        nextBus: ArrivalInfo(
          // Half a minute of slack so a slow test run still reads 20 min.
          estimatedArrival: DateTime.now().add(
            const Duration(minutes: 20, seconds: 30),
          ),
          load: 'SEA',
          feature: 'WAB',
          type: 'SD',
          monitored: !scheduled,
          lat: scheduled ? null : 1.3,
          lng: scheduled ? null : 103.8,
        ),
      ),
    ];
  }
}

class _NoFavourites extends FavouritesService {
  _NoFavourites() : super(box: _NullBox());
  @override
  bool isFavourite(String busStopCode, String serviceNo) => false;
}

// FavouritesService needs a box; the screen only calls isFavourite here.
class _NullBox extends Fake implements Box<Favourite> {}

void main() {
  late _FakeClock clock;
  late _FlakyApi api;

  Future<void> pumpDetail(WidgetTester tester, {HintService? hints}) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<LtaApiService>.value(value: api),
          Provider<FavouritesService>.value(value: _NoFavourites()),
          Provider<AppClock>.value(value: clock),
          Provider<HintService>.value(value: hints ?? HintService()),
        ],
        child: const MaterialApp(
          home: StopDetailScreen(
            busStopCode: '44229',
            stopDescription: 'Bt Batok Int',
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  setUp(() {
    clock = _FakeClock(DateTime(2026, 12, 1, 8));
    api = _FlakyApi();
  });

  testWidgets('refresh failure keeps old times and greys after 90 s', (
    tester,
  ) async {
    await pumpDetail(tester);
    expect(find.text('Updated 0 s ago'), findsOneWidget);
    ArrivalTimeText first() =>
        tester.widget<ArrivalTimeText>(find.byType(ArrivalTimeText).first);
    expect(first().stale, isFalse);

    api.fail = true;
    for (var i = 1; i <= 3; i++) {
      clock.t = clock.t.add(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 30));
      await tester.pump();
      expect(find.text('20 min'), findsOneWidget, reason: 'old times kept');
      expect(first().stale, isFalse, reason: '${30 * i} s is not stale');
    }

    clock.t = clock.t.add(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(first().stale, isTrue);
    expect(
      find.text("Couldn't refresh. Showing times from 2 min ago."),
      findsOneWidget,
    );

    api.fail = false;
    clock.t = clock.t.add(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(first().stale, isFalse);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('"Why might this be wrong?" opens the sheet', (tester) async {
    await pumpDetail(tester);

    await tester.tap(find.text('Why might this be wrong?'));
    await tester.pumpAndSettle();

    expect(find.byType(WhyWrongSheet), findsOneWidget);
    expect(find.textContaining('same LTA feed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('first scheduled time shows the hint once', (tester) async {
    api.scheduled = true;
    final hints = HintService();
    await pumpDetail(tester, hints: hints);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(SnackBar), findsOneWidget);
    expect(hints.shouldShow(HintService.schedHint), isFalse);
    await tester.pumpWidget(const SizedBox());
  });
}
