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
      f.map,
      f.widget,
      f.liveActivity,
      f.alerts,
      f.alightAlert,
      f.siri,
    ], everyElement(isTrue));
    expect([f.pinShortcut, f.qsTile], everyElement(isFalse));

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    f = PlatformFeatures.current;
    expect([
      f.map,
      f.widget,
      f.pinShortcut,
      f.qsTile,
      f.alerts,
      f.alightAlert,
    ], everyElement(isTrue));
    expect([f.liveActivity, f.siri], everyElement(isFalse));
  });

  test('tests can override', () {
    PlatformFeatures.debugOverride = const PlatformFeatures(siri: true);
    expect(PlatformFeatures.current.siri, isTrue);
    expect(PlatformFeatures.current.map, isFalse);
  });
}
