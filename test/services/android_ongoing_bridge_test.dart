import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/services/android_ongoing_bridge.dart';

class FakeForeground implements ForegroundController {
  bool running = false;
  int starts = 0;
  int stops = 0;
  String text = '';

  @override
  Future<void> start({required String title, required String text}) async {
    running = true;
    starts++;
    this.text = text;
  }

  @override
  Future<void> update({required String text}) async => this.text = text;

  @override
  Future<void> stop() async {
    running = false;
    stops++;
  }
}

final _t0 = DateTime(2026, 12, 4, 8, 12);

Map<String, dynamic> _data({
  int inMin = 6,
  bool live = true,
  bool hasBus = true,
  DateTime? fetchedAt,
}) => {
  'serviceNo': '961',
  'title': 'Bt Batok Int',
  'busStopCode': '43009',
  'hasBus': hasBus,
  'etaMs': _t0
      .add(Duration(minutes: inMin, seconds: 20))
      .millisecondsSinceEpoch,
  'live': live,
  'fetchedAtMs': (fetchedAt ?? _t0).millisecondsSinceEpoch,
  'estimateFrom': '08:12',
  'thresholdMin': 3,
};

void main() {
  test('live time and estimate time', () {
    expect(
      ongoingText(_data(), _t0),
      'Watching 961 at Bt Batok Int: 6 min, live · estimate from 08:12',
    );
  });

  test('scheduled time is labelled in the notification', () {
    expect(ongoingText(_data(live: false), _t0), contains('6 min, scheduled'));
  });

  test('refresh failures for 2 min show warning', () {
    final t = _t0.add(const Duration(minutes: 2, seconds: 1));
    expect(
      ongoingText(_data(), t),
      "Watching 961 at Bt Batok Int: 4 min, live · couldn't refresh since 08:12",
    );
    expect(
      ongoingText(_data(), _t0.add(const Duration(minutes: 2))),
      contains('estimate from 08:12'),
    );
  });

  test('arriving and no bus', () {
    expect(ongoingText(_data(inMin: 0), _t0), contains('arriving'));
    expect(
      ongoingText(_data(hasBus: false), _t0),
      'Watching 961 at Bt Batok Int: no bus right now · estimate from 08:12',
    );
  });

  test('one service for all alerts; stops with the last', () async {
    final fg = FakeForeground();
    final bridge = AndroidOngoingBridge(fg, now: () => _t0);
    expect(await bridge.areEnabled(), isTrue);

    final a = await bridge.start('a', _data(), staleDate: _t0);
    final b = await bridge.start('b', {
      ..._data(),
      'serviceNo': '173',
    }, staleDate: _t0);
    expect(fg.starts, 1);
    expect(fg.text, contains('961'));
    expect(fg.text, contains('173'));

    await bridge.update(a!, _data(live: false), staleDate: _t0);
    expect(fg.text, contains('scheduled'));

    await bridge.end(a);
    expect(fg.running, isTrue);
    expect(fg.text, isNot(contains('961')));
    await bridge.end(b!);
    expect(fg.running, isFalse);
    expect(fg.stops, 1);
  });

  test('the countdown moves on each tick', () async {
    var now = _t0;
    final fg = FakeForeground();
    final bridge = AndroidOngoingBridge(fg, now: () => now);
    await bridge.start('a', _data(), staleDate: _t0);
    expect(fg.text, contains('6 min'));
    now = _t0.add(const Duration(minutes: 1));
    await bridge.refresh();
    expect(fg.text, contains('5 min'));
  });
}
