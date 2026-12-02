import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/screens/map_tab.dart';
import 'package:where_is_my_bus/services/tile_config.dart';

BusStop _stop(String code, String name, double lat, double lng) => BusStop(
  busStopCode: code,
  description: name,
  latitude: lat,
  longitude: lng,
);

void main() {
  final stops = [
    _stop('44229', 'Bt Batok Int', 1.3500, 103.7500),
    _stop('44221', 'Opp Blk 123', 1.3510, 103.7510),
    _stop('44220', 'Blk 120', 1.3490, 103.7495),
  ];

  Widget app({ValueChanged<BusStop>? onTap}) => Provider.value(
    value: TileConfig.offline(),
    child: MaterialApp(
      home: Scaffold(
        body: SizedBox(
          height: 500,
          child: MapTab(
            stops: stops,
            lat: 1.3501,
            lng: 103.7502,
            onStopTap: onTap ?? (_) {},
          ),
        ),
      ),
    ),
  );

  testWidgets('nearby map shows a marker per stop within 500 m', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.byType(FlutterMap), findsOneWidget);
    for (final s in stops) {
      expect(find.byKey(ValueKey('stop-${s.busStopCode}')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('you-are-here')), findsOneWidget);
  });

  testWidgets('tapping a marker opens Stop Detail', (tester) async {
    BusStop? tapped;
    await tester.pumpWidget(app(onTap: (s) => tapped = s));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('stop-44221')));
    await tester.pumpAndSettle();
    expect(tapped?.busStopCode, '44221');
  });

  testWidgets('attribution is visible', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.textContaining('OneMap'), findsOneWidget);
    expect(find.textContaining('Singapore Land Authority'), findsOneWidget);
  });
}
