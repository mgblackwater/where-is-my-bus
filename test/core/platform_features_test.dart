import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/platform_features.dart';

void main() {
  tearDown(() {
    PlatformFeatures.debugOverride = null;
    debugDefaultTargetPlatformOverride = null;
  });

  test('what has shipped on each platform', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    var f = PlatformFeatures.current;
    expect([
      f.widget,
      f.liveActivity,
      f.alerts,
      f.alightAlert,
      f.siri,
    ], everyElement(isTrue));
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    f = PlatformFeatures.current;
    expect(f.widget, isTrue);
    expect([
      f.liveActivity,
      f.alerts,
      f.alightAlert,
      f.siri,
    ], everyElement(isFalse));

    for (final p in [TargetPlatform.iOS, TargetPlatform.android]) {
      debugDefaultTargetPlatformOverride = p;
      final f = PlatformFeatures.current;
      expect(f.map, isTrue, reason: '$p');
      expect([f.pinShortcut, f.qsTile], everyElement(isFalse), reason: '$p');
    }
  });

  test('tests can override', () {
    PlatformFeatures.debugOverride = const PlatformFeatures(siri: true);
    expect(PlatformFeatures.current.siri, isTrue);
    expect(PlatformFeatures.current.map, isFalse);
  });
}
