import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/last_bus.dart';
import 'package:where_is_my_bus/models/bus_route_stop.dart';

BusRouteStop _r({
  String wdFirst = '0530',
  String wdLast = '2335',
  String satFirst = '0600',
  String satLast = '0030',
  String sunFirst = '-',
  String sunLast = '-',
}) => BusRouteStop(
  serviceNo: '961',
  operator: 'SMRT',
  direction: 1,
  stopSequence: 1,
  busStopCode: '44229',
  distanceKm: 0,
  wdFirst: wdFirst,
  wdLast: wdLast,
  satFirst: satFirst,
  satLast: satLast,
  sunFirst: sunFirst,
  sunLast: sunLast,
);

void main() {
  // 2026-12-04 is a Friday, 12-05 a Saturday, 12-06 a Sunday.
  test('dayTypeOf', () {
    expect(dayTypeOf(DateTime(2026, 12, 4, 12)), DayType.weekday);
    expect(dayTypeOf(DateTime(2026, 12, 5, 12)), DayType.saturday);
    expect(dayTypeOf(DateTime(2026, 12, 6, 12)), DayType.sunday);
    // Before 4 am still belongs to the previous service day.
    expect(dayTypeOf(DateTime(2026, 12, 6, 1)), DayType.saturday);
  });

  test('0030 last bus counts as the same service day', () {
    // Saturday 23:50: the 0030 last bus is 40 min later, on Sunday's date.
    expect(
      lastBusToday(_r(), DateTime(2026, 12, 5, 23, 50)),
      DateTime(2026, 12, 6, 0, 30),
    );
    // Sunday 00:10 is still Saturday's service day.
    expect(
      lastBusToday(_r(), DateTime(2026, 12, 6, 0, 10)),
      DateTime(2026, 12, 6, 0, 30),
    );
  });

  test("'-' means no service", () {
    expect(lastBusToday(_r(), DateTime(2026, 12, 6, 12)), isNull);
    expect(firstBusToday(_r(), DateTime(2026, 12, 6, 12)), isNull);
    expect(lastBusSoon(_r(), DateTime(2026, 12, 6, 12)), isFalse);
    expect(lastBusToday(_r(wdLast: ''), DateTime(2026, 12, 4, 12)), isNull);
  });

  test('Saturday uses SAT columns', () {
    final sat = DateTime(2026, 12, 5, 12);
    expect(firstBusToday(_r(), sat), DateTime(2026, 12, 5, 6, 0));
    expect(timesFor(_r(), DayType.saturday), ('0600', '0030'));
    expect(timesFor(_r(), DayType.weekday), ('0530', '2335'));
  });

  test('chip shows at 23:10 when last bus is 23:35', () {
    expect(lastBusSoon(_r(), DateTime(2026, 12, 4, 23, 10)), isTrue);
    expect(lastBusSoon(_r(), DateTime(2026, 12, 4, 23, 0)), isFalse);
    // After the last bus has gone, no chip.
    expect(lastBusSoon(_r(), DateTime(2026, 12, 4, 23, 40)), isFalse);
    // Saturday 00:10 with a 00:30 last bus.
    expect(lastBusSoon(_r(), DateTime(2026, 12, 6, 0, 10)), isTrue);
  });

  test('formatHhmm', () {
    expect(formatHhmm('0530'), '05:30');
    expect(formatHhmm('-'), 'No service');
  });

  test('sgTime converts any device time zone to Singapore', () {
    final utc = DateTime.utc(2026, 12, 4, 15, 30);
    final sg = sgTime(utc);
    expect(sg.hour, 23);
    expect(sg.minute, 30);
    expect(sg.isUtc, isFalse);
  });
}
