import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/alert_rules.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';
import 'package:where_is_my_bus/services/arrival_alert_service.dart';
import 'package:where_is_my_bus/services/live_activity_bridge.dart';
import 'package:where_is_my_bus/services/reminder_scheduler.dart';

class FakeActivities implements LiveActivityBridge {
  bool enabled = true;
  final Map<String, Map<String, dynamic>> live = {};
  final Map<String, DateTime> stale = {};
  final List<String> ended = [];
  int _n = 0;

  @override
  Future<bool> areEnabled() async => enabled;

  @override
  Future<String?> start(
    String id,
    Map<String, dynamic> data, {
    required DateTime staleDate,
  }) async {
    final aid = 'act${_n++}';
    live[aid] = data;
    stale[aid] = staleDate;
    return aid;
  }

  @override
  Future<void> update(
    String activityId,
    Map<String, dynamic> data, {
    required DateTime staleDate,
  }) async {
    live[activityId] = {...live[activityId]!, ...data};
    stale[activityId] = staleDate;
  }

  @override
  Future<void> end(String activityId) async {
    live.remove(activityId);
    ended.add(activityId);
  }
}

class FakeReminders implements ReminderScheduler {
  bool allow = true;
  final Map<int, (DateTime, String)> scheduled = {};
  final List<String> shownNow = [];

  @override
  Future<bool> requestPermission() async => allow;

  @override
  Future<void> schedule(
    int id,
    DateTime at, {
    required String title,
    required String body,
    required String payload,
  }) async => scheduled[id] = (at, body);

  @override
  Future<void> showNow(
    int id, {
    required String title,
    required String body,
    required String payload,
  }) async => shownNow.add(body);

  @override
  Future<void> cancel(int id) async => scheduled.remove(id);

  @override
  Stream<String> get taps => const Stream.empty();
}

final _t0 = DateTime(2026, 12, 4, 8, 12);

AlertRequest _req(String id, {String svc = '961'}) => AlertRequest(
  id: id,
  busStopCode: '44229',
  serviceNo: svc,
  title: 'Bt Batok Int',
  thresholdMin: 3,
  startedAt: _t0,
);

List<BusArrival> _data(
  Duration inTime, {
  String svc = '961',
  bool live = true,
}) => [
  BusArrival(
    serviceNo: svc,
    operator: 'SMRT',
    nextBus: ArrivalInfo(
      estimatedArrival: _t0.add(inTime),
      load: 'SEA',
      feature: '',
      type: 'SD',
      monitored: live,
      lat: live ? 1.3 : null,
      lng: live ? 103.8 : null,
    ),
  ),
];

void main() {
  late FakeActivities activities;
  late FakeReminders reminders;
  late ArrivalAlertService service;

  setUp(() {
    activities = FakeActivities();
    reminders = FakeReminders();
    service = ArrivalAlertService(
      activities: activities,
      reminders: reminders,
      now: () => _t0,
    );
  });

  test(
    'start creates an activity and onFetch schedules the reminder',
    () async {
      expect(await service.start(_req('a')), isTrue);
      expect(activities.live, hasLength(1));
      await service.onFetch('a', _data(const Duration(minutes: 10)), _t0);

      final data = activities.live.values.single;
      expect(data['serviceNo'], '961');
      expect(data['live'], true);
      expect(
        data['etaMs'],
        _t0.add(const Duration(minutes: 10)).millisecondsSinceEpoch,
      );
      expect(
        activities.stale.values.single,
        _t0.add(const Duration(minutes: 3)),
      );
      final (at, body) = reminders.scheduled.values.single;
      expect(at, _t0.add(const Duration(minutes: 7)));
      expect(body, contains('estimate from 08:12'));
    },
  );

  test('third alert refused', () async {
    expect(await service.start(_req('a')), isTrue);
    expect(await service.start(_req('b', svc: '173')), isTrue);
    expect(await service.start(_req('c', svc: '174')), isFalse);
    expect(service.lastError, contains('2'));
    expect(service.current, hasLength(2));
  });

  test('starting the same bus twice does not add a second alert', () async {
    expect(await service.start(_req('a')), isTrue);
    expect(await service.start(_req('a2')), isTrue);
    expect(service.current, hasLength(1));
  });

  test('onFetch re-schedules reminder to new ETA', () async {
    await service.start(_req('a'));
    await service.onFetch('a', _data(const Duration(minutes: 10)), _t0);
    final later = _t0.add(const Duration(seconds: 20));
    await service.onFetch('a', _data(const Duration(minutes: 13)), later);
    final (at, _) = reminders.scheduled.values.single;
    expect(at, _t0.add(const Duration(minutes: 10)));
    expect(
      activities.stale.values.single,
      later.add(const Duration(minutes: 3)),
    );
  });

  test('inside the threshold it notifies now, once', () async {
    await service.start(_req('a'));
    await service.onFetch('a', _data(const Duration(minutes: 2)), _t0);
    await service.onFetch(
      'a',
      _data(const Duration(minutes: 1, seconds: 40)),
      _t0.add(const Duration(seconds: 20)),
    );
    expect(reminders.shownNow, hasLength(1));
    expect(reminders.scheduled, isEmpty);
  });

  test('permission denied returns false and explains', () async {
    reminders.allow = false;
    expect(await service.start(_req('a')), isFalse);
    expect(service.lastError, contains('notifications'));
    expect(activities.live, isEmpty);
  });

  test('stop ends the activity and cancels the reminder', () async {
    await service.start(_req('a'));
    await service.onFetch('a', _data(const Duration(minutes: 10)), _t0);
    final emitted = <List<AlertRequest>>[];
    final sub = service.active.listen(emitted.add);
    await service.stop('a');
    await Future<void>.delayed(Duration.zero);
    expect(activities.live, isEmpty);
    expect(reminders.scheduled, isEmpty);
    expect(service.current, isEmpty);
    expect(emitted.last, isEmpty);
    await sub.cancel();
  });

  test('ends itself 5 min after the bus is due', () async {
    await service.start(_req('a'));
    await service.onFetch('a', _data(const Duration(minutes: 10)), _t0);
    await service.tick(_t0.add(const Duration(minutes: 15, seconds: 1)));
    expect(service.current, isEmpty);
    expect(activities.ended, hasLength(1));
  });

  test('ends itself after 60 min even with no data', () async {
    await service.start(_req('a'));
    await service.tick(_t0.add(const Duration(minutes: 59)));
    expect(service.current, hasLength(1));
    await service.tick(_t0.add(const Duration(minutes: 60, seconds: 1)));
    expect(service.current, isEmpty);
  });

  test('without Live Activities, the reminder still works', () async {
    activities.enabled = false;
    expect(await service.start(_req('a')), isTrue);
    await service.onFetch('a', _data(const Duration(minutes: 10)), _t0);
    expect(activities.live, isEmpty);
    expect(reminders.scheduled, hasLength(1));
  });

  test('scheduled bus is marked in the activity', () async {
    await service.start(_req('a'));
    await service.onFetch(
      'a',
      _data(const Duration(minutes: 10), live: false),
      _t0,
    );
    expect(activities.live.values.single['live'], false);
    expect(reminders.scheduled.values.single.$2, contains('scheduled'));
  });
}
