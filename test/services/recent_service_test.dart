import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:where_is_my_bus/services/recent_service.dart';

void main() {
  late Box<dynamic> box;

  setUp(() async {
    final dir = await Directory.systemTemp.createTemp('recent');
    Hive.init(dir.path);
    box = await Hive.openBox<dynamic>('recent');
  });

  tearDown(() => Hive.close());

  test('keeps the last 5 stop codes, newest first, no duplicates', () async {
    final recent = RecentService(box: box);
    for (final c in ['1', '2', '3', '4', '5', '6']) {
      await recent.add(c);
    }
    expect(recent.codes, ['6', '5', '4', '3', '2']);

    await recent.add('4');
    expect(recent.codes, ['4', '6', '5', '3', '2']);
  });

  test('remove and clear', () async {
    final recent = RecentService(box: box);
    await recent.add('1');
    await recent.add('2');
    await recent.remove('1');
    expect(recent.codes, ['2']);
    await recent.clear();
    expect(recent.codes, isEmpty);
  });
}
