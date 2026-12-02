import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/models/bus_stop.dart';
import 'package:where_is_my_bus/services/tile_config.dart';
import 'package:where_is_my_bus/widgets/route_map.dart';

BusStop _stop(String code, double lat) => BusStop(
  busStopCode: code,
  description: 'Stop $code',
  latitude: lat,
  longitude: 103.75,
);

ArrivalInfo _bus(int min, {required bool live, double lat = 1.31}) =>
    ArrivalInfo(
      estimatedArrival: DateTime.now().add(Duration(minutes: min, seconds: 30)),
      load: 'SEA',
      feature: '',
      type: 'SD',
      monitored: live,
      lat: live ? lat : null,
      lng: live ? 103.75 : null,
    );

void main() {
  final stops = [_stop('A', 1.30), _stop('B', 1.32), _stop('C', 1.34)];

  testWidgets('route map shows stops in order and only live buses', (
    tester,
  ) async {
    await tester.pumpWidget(
      Provider.value(
        value: TileConfig.offline(),
        child: MaterialApp(
          home: Scaffold(
            body: RouteMap(
              stops: stops,
              highlightCode: 'B',
              buses: [
                _bus(3, live: true, lat: 1.31),
                _bus(9, live: false),
                _bus(15, live: true, lat: 1.305),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final layer = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
    expect(layer.polylines.single.points, [
      const LatLng(1.30, 103.75),
      const LatLng(1.32, 103.75),
      const LatLng(1.34, 103.75),
    ]);
    for (final code in ['A', 'B', 'C']) {
      expect(find.byKey(ValueKey('stop-$code')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('bus-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('bus-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('bus-2')), findsNothing);
    expect(find.text('3 min'), findsOneWidget);
    expect(find.text('15 min'), findsOneWidget);
    expect(find.text('9 min'), findsNothing);
    expect(find.text('Line joins stops; not the exact road.'), findsOneWidget);
    expect(find.textContaining('OneMap'), findsOneWidget);
  });
}
