import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/arrival_trust.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';

final _t0 = DateTime(2026, 12, 1, 8);

ArrivalInfo _info(
  Duration inTime, {
  DateTime? now,
  double? lat = 1.3,
  double? lng = 103.8,
  bool monitored = true,
}) => ArrivalInfo(
  estimatedArrival: (now ?? _t0).add(inTime),
  load: 'SEA',
  feature: '',
  type: 'SD',
  monitored: monitored,
  lat: lat,
  lng: lng,
);

void main() {
  group('StuckTracker', () {
    test('live bus is live; scheduled bus is scheduled', () {
      final t = StuckTracker();
      final live = _info(const Duration(minutes: 4));
      t.observe('44229', '961', live, _t0);
      expect(t.trustOf('44229', '961', live, _t0), ArrivalTrust.live);

      final sched = _info(const Duration(minutes: 4), monitored: false);
      expect(t.trustOf('44229', '961', sched, _t0), ArrivalTrust.scheduled);
      final ghost = _info(const Duration(minutes: 4), lat: null, lng: null);
      expect(t.trustOf('44229', '961', ghost, _t0), ArrivalTrust.scheduled);
    });

    test('stuck after 3 observations with no movement', () {
      final t = StuckTracker();
      ArrivalInfo? last;
      for (var i = 0; i < 3; i++) {
        final now = _t0.add(Duration(seconds: 30 * i));
        last = _info(
          const Duration(seconds: 30),
          now: now,
          lat: 1.3 + i * 1e-5,
        );
        expect(
          t.trustOf('44229', '961', last, now),
          ArrivalTrust.live,
          reason: 'before observation ${i + 1}',
        );
        t.observe('44229', '961', last, now);
      }
      final now = _t0.add(const Duration(seconds: 60));
      expect(t.trustOf('44229', '961', last!, now), ArrivalTrust.stuck);
      // Other services and stops are not affected.
      expect(t.trustOf('44229', '962', last, now), ArrivalTrust.live);
      expect(t.trustOf('44221', '961', last, now), ArrivalTrust.live);
    });

    test('not stuck after only 2 observations', () {
      final t = StuckTracker();
      for (var i = 0; i < 2; i++) {
        final now = _t0.add(Duration(seconds: 30 * i));
        t.observe('44229', '961', _info(Duration.zero, now: now), now);
      }
      final now = _t0.add(const Duration(seconds: 30));
      expect(
        t.trustOf('44229', '961', _info(Duration.zero, now: now), now),
        ArrivalTrust.live,
      );
    });

    test('not stuck if bus moved 60 m', () {
      final t = StuckTracker();
      // 60 m north is about 0.00054 degrees of latitude.
      const lats = [1.3, 1.3002, 1.30054];
      late ArrivalInfo last;
      late DateTime now;
      for (var i = 0; i < 3; i++) {
        now = _t0.add(Duration(seconds: 30 * i));
        last = _info(const Duration(seconds: 40), now: now, lat: lats[i]);
        t.observe('44229', '961', last, now);
      }
      expect(t.trustOf('44229', '961', last, now), ArrivalTrust.live);
    });

    test('not stuck when the estimate is more than 1 min away', () {
      final t = StuckTracker();
      late ArrivalInfo last;
      late DateTime now;
      for (var i = 0; i < 4; i++) {
        now = _t0.add(Duration(seconds: 30 * i));
        last = _info(const Duration(minutes: 3), now: now);
        t.observe('44229', '961', last, now);
      }
      expect(t.trustOf('44229', '961', last, now), ArrivalTrust.live);
    });

    test('reset when estimate jumps out', () {
      final t = StuckTracker();
      for (var i = 0; i < 3; i++) {
        final now = _t0.add(Duration(seconds: 30 * i));
        t.observe('44229', '961', _info(Duration.zero, now: now), now);
      }
      final now = _t0.add(const Duration(seconds: 90));
      final next = _info(const Duration(minutes: 9), now: now);
      t.observe('44229', '961', next, now);
      expect(t.trustOf('44229', '961', next, now), ArrivalTrust.live);

      // The next bus must again be seen 3 times before it is stuck.
      for (var i = 1; i <= 2; i++) {
        final later = now.add(Duration(minutes: 8, seconds: 30 * i));
        final close = _info(Duration.zero, now: later);
        t.observe('44229', '961', close, later);
        expect(t.trustOf('44229', '961', close, later), ArrivalTrust.live);
      }
    });
  });

  test('ageLabel', () {
    expect(ageLabel(const Duration(seconds: 0)), 'Updated 0 s ago');
    expect(ageLabel(const Duration(seconds: 12)), 'Updated 12 s ago');
    expect(ageLabel(const Duration(seconds: 59)), 'Updated 59 s ago');
    expect(ageLabel(const Duration(seconds: 60)), 'Updated 1 min ago');
    expect(ageLabel(const Duration(seconds: 150)), 'Updated 2 min ago');
    expect(ageLabel(const Duration(seconds: -3)), 'Updated 0 s ago');
  });

  test('isStale boundary at 90 s', () {
    expect(isStale(_t0, _t0.add(const Duration(seconds: 90))), isFalse);
    expect(
      isStale(_t0, _t0.add(const Duration(seconds: 90, milliseconds: 1))),
      isTrue,
    );
    expect(isStale(_t0, _t0.add(const Duration(seconds: 30))), isFalse);
  });
}
