import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/widget_snapshot.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/models/favourite.dart';

final _t0 = DateTime(2026, 12, 4, 8, 12);

Favourite _fav(String stop, String svc, {String? name}) => Favourite(
  busStopCode: stop,
  serviceNo: svc,
  stopDescription: 'Stop $stop',
  sortOrder: 0,
  customName: name,
);

ArrivalInfo _bus(int min, {bool live = true}) => ArrivalInfo(
  estimatedArrival: _t0.add(Duration(minutes: min, seconds: 20)),
  load: 'SEA',
  feature: '',
  type: 'SD',
  monitored: live,
  lat: live ? 1.3 : null,
  lng: live ? 103.8 : null,
);

void main() {
  test('snapshot round-trips JSON', () {
    final snap = WidgetSnapshot(
      fetchedAt: _t0,
      rows: [
        WidgetRow(
          busStopCode: '44229',
          serviceNo: '961M',
          title: 'Home',
          minutes: [3, null],
          live: [true, false],
        ),
      ],
    );
    final back = WidgetSnapshot.fromJson(snap.toJson());
    expect(back.fetchedAt, _t0);
    expect(back.rows.single.serviceNo, '961M');
    expect(back.rows.single.title, 'Home');
    expect(back.rows.single.minutes, [3, null]);
    expect(back.rows.single.live, [true, false]);
    expect(back.toJson(), snap.toJson());
  });

  test('stale snapshot is flagged', () {
    final snap = WidgetSnapshot(fetchedAt: _t0, rows: const []);
    expect(snap.isStale(_t0.add(const Duration(minutes: 5))), isFalse);
    expect(
      snap.isStale(_t0.add(const Duration(minutes: 5, seconds: 1))),
      isTrue,
    );
  });

  test('rows follow favourite order and cap at 4', () {
    final favs = [
      _fav('A', '1', name: 'Work'),
      _fav('B', '2'),
      _fav('C', '3'),
      _fav('D', '4'),
      _fav('E', '5'),
    ];
    final arrivals = <String, BusArrival>{
      'A_1': BusArrival(
        serviceNo: '1',
        operator: 'SBST',
        nextBus: _bus(3),
        nextBus2: _bus(12, live: false),
      ),
      'C_3': BusArrival(serviceNo: '3', operator: 'SBST', nextBus: _bus(0)),
    };

    final snap = WidgetSnapshot.fromFavourites(
      favs,
      (f) => arrivals[f.key],
      fetchedAt: _t0,
      now: _t0,
    );

    expect(snap.rows.map((r) => r.serviceNo), ['1', '2', '3', '4']);
    expect(snap.rows[0].title, 'Work');
    expect(snap.rows[1].title, 'Stop B');
    expect(snap.rows[0].minutes, [3, 12]);
    expect(snap.rows[0].live, [true, false]);
    // No arrival: no times.
    expect(snap.rows[1].minutes, [null, null]);
    expect(snap.rows[2].minutes, [0, null]);
  });
}
