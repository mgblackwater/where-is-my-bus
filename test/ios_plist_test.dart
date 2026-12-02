import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Review Focus 5: background location only for get-off alerts, and never
/// the "Always" permission.
void main() {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();

  test('has location background mode, has no Always usage string', () {
    final modes = RegExp(
      r'<key>UIBackgroundModes</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist);
    expect(modes, isNotNull);
    expect(modes!.group(1), contains('<string>location</string>'));
    expect(
      plist,
      isNot(contains('NSLocationAlwaysAndWhenInUseUsageDescription')),
    );
    expect(plist, isNot(contains('NSLocationAlwaysUsageDescription')));
    expect(plist, contains('NSLocationWhenInUseUsageDescription'));
  });

  test('the location text mentions get-off alerts and stays on the phone', () {
    final text = RegExp(
      r'<key>NSLocationWhenInUseUsageDescription</key>\s*<string>(.*?)</string>',
    ).firstMatch(plist)!.group(1)!;
    expect(text, contains('get-off'));
    expect(text, contains('stays on your phone'));
  });
}
