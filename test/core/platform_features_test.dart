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
    expect(PlatformFeatures.current.widget, isTrue);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(PlatformFeatures.current.widget, isFalse);

    for (final p in [TargetPlatform.iOS, TargetPlatform.android]) {
      debugDefaultTargetPlatformOverride = p;
      final f = PlatformFeatures.current;
      expect(f.map, isTrue, reason: '$p');
      expect(
        [
          f.liveActivity,
          f.alerts,
          f.alightAlert,
          f.siri,
          f.pinShortcut,
          f.qsTile,
        ],
        everyElement(isFalse),
        reason: '$p',
      );
    }
  });

  test('tests can override', () {
    PlatformFeatures.debugOverride = const PlatformFeatures(siri: true);
    expect(PlatformFeatures.current.siri, isTrue);
    expect(PlatformFeatures.current.map, isFalse);
  });
}
