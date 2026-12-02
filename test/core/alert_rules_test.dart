import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/alert_rules.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';

final _t0 = DateTime(2026, 12, 4, 8, 12);

AlertRequest _req({int threshold = 3, DateTime? startedAt}) => AlertRequest(
  id: 'a1',
  busStopCode: '44229',
  serviceNo: '961',
  title: 'Bt Batok Int',
  thresholdMin: threshold,
  startedAt: startedAt ?? _t0,
);

ArrivalInfo _bus(Duration inTime, {bool live = true}) => ArrivalInfo(
  estimatedArrival: _t0.add(inTime),
  load: 'SEA',
  feature: '',
  type: 'SD',
  monitored: live,
  lat: live ? 1.3 : null,
  lng: live ? 103.8 : null,
);

void main() {
  test('reminderAt is ETA minus threshold', () {
    final next = _bus(const Duration(minutes: 10));
    expect(
      AlertRules.reminderAt(_req(threshold: 3), next, now: _t0),
      _t0.add(const Duration(minutes: 7)),
    );
  });

  test('no reminder if already inside threshold, notify now instead', () {
    final next = _bus(const Duration(minutes: 2));
    expect(AlertRules.reminderAt(_req(threshold: 3), next, now: _t0), isNull);
    expect(AlertRules.notifyNow(_req(threshold: 3), next, now: _t0), isTrue);
    // Not if the bus has already gone.
    expect(
      AlertRules.notifyNow(_req(), _bus(const Duration(minutes: -1)), now: _t0),
      isFalse,
    );
    // Not when the reminder is still in the future.
    expect(
      AlertRules.notifyNow(_req(), _bus(const Duration(minutes: 9)), now: _t0),
      isFalse,
    );
  });

  test('reminder text names the estimate time', () {
    final text = AlertRules.reminderText(
      _req(),
      _bus(const Duration(minutes: 10)),
      _t0,
    );
    expect(
      text,
      '961 should be about 3 min from Bt Batok Int (estimate from 08:12). '
      'Open for the live time.',
    );
  });

  test('scheduled time is labelled', () {
    final text = AlertRules.reminderText(
      _req(),
      _bus(const Duration(minutes: 10), live: false),
      _t0,
    );
    expect(text, contains('scheduled'));
    expect(text, contains('estimate from 08:12'));
  });

  test('staleDate is 3 min after fetch', () {
    expect(AlertRules.staleDate(_t0), _t0.add(const Duration(minutes: 3)));
  });

  test('activity ends 5 min after due and at 60 min', () {
    // Due in 10 min: ends at due + 5.
    expect(
      AlertRules.endAt(_req(), _bus(const Duration(minutes: 10))),
      _t0.add(const Duration(minutes: 15)),
    );
    // Due in 80 min: capped at 60 min after start.
    expect(
      AlertRules.endAt(_req(), _bus(const Duration(minutes: 80))),
      _t0.add(const Duration(minutes: 60)),
    );
    // No bus: 60 min after start.
    expect(
      AlertRules.endAt(_req(), null),
      _t0.add(const Duration(minutes: 60)),
    );
  });

  test('phase', () {
    final r = _req();
    final lastOk = _t0;
    expect(
      AlertRules.phase(
        r,
        _bus(const Duration(minutes: 10)),
        now: _t0,
        lastOk: lastOk,
      ),
      AlertPhase.watching,
    );
    expect(
      AlertRules.phase(
        r,
        _bus(const Duration(minutes: 2)),
        now: _t0,
        lastOk: lastOk,
      ),
      AlertPhase.due,
    );
    expect(
      AlertRules.phase(
        r,
        _bus(const Duration(seconds: -10)),
        now: _t0,
        lastOk: lastOk,
      ),
      AlertPhase.arrived,
    );
    expect(
      AlertRules.phase(
        r,
        _bus(const Duration(minutes: 10)),
        now: _t0.add(const Duration(minutes: 4)),
        lastOk: lastOk,
      ),
      AlertPhase.failing,
    );
    expect(
      AlertRules.phase(
        r,
        _bus(const Duration(minutes: 10)),
        now: _t0.add(const Duration(minutes: 16)),
        lastOk: lastOk,
      ),
      AlertPhase.expired,
    );
  });
}
