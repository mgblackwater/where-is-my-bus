import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/widget_snapshot.dart';
import 'package:where_is_my_bus/models/bus_arrival.dart';

/// The same fixture files are read by ios/RunnerTests/SharedSwiftTests.swift,
/// so Dart and Swift agree on the snapshot format and the live rule.
void main() {
  test('snapshot fixture round-trips exactly', () {
    final json = File('test/fixtures/widget_snapshot.json').readAsStringSync();
    final snap = WidgetSnapshot.fromJson(json);
    expect(snap.rows, hasLength(2));
    expect(snap.rows.first.minutes, [3, null]);
    expect(jsonDecode(snap.toJson()), jsonDecode(json));
  });

  test(
    'Swift parser matches Dart rule: live only with Monitored 1 and a real position',
    () {
      final cases =
          jsonDecode(
                File(
                  'test/fixtures/arrival_rule_cases.json',
                ).readAsStringSync(),
              )
              as List;
      for (final c in cases.cast<Map<String, dynamic>>()) {
        final info = ArrivalInfo.fromJson({
          'EstimatedArrival': '2026-12-04T08:00:00+08:00',
          'Load': 'SEA',
          'Feature': '',
          'Type': 'SD',
          if (c.containsKey('Monitored')) 'Monitored': c['Monitored'],
          'Latitude': c['Latitude'],
          'Longitude': c['Longitude'],
        });
        expect(info.isLive, c['live'], reason: c['note'] as String);
      }
    },
  );
}
