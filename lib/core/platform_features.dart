import 'package:flutter/foundation.dart';

/// Which features have shipped on this platform. A feature stays hidden
/// until its flag is true here; later tasks turn the flags on.
@immutable
class PlatformFeatures {
  final bool widget;
  final bool liveActivity;
  final bool alerts;
  final bool alightAlert;
  final bool siri;
  final bool pinShortcut;
  final bool qsTile;
  final bool map;

  const PlatformFeatures({
    this.widget = false,
    this.liveActivity = false,
    this.alerts = false,
    this.alightAlert = false,
    this.siri = false,
    this.pinShortcut = false,
    this.qsTile = false,
    this.map = false,
  });

  static const PlatformFeatures _ios = PlatformFeatures(
    map: true,
    widget: true, // Task 11
    liveActivity: true, // Task 12
    alerts: true, // Task 12
    alightAlert: true, // Task 13
    siri: true, // Task 14
  );
  static const PlatformFeatures _android = PlatformFeatures(
    map: true,
    widget: true, // Task 17
    pinShortcut: true, // Task 18
    qsTile: true, // Task 18
    alerts: true, // Task 19
    alightAlert: true, // Task 19
  );

  static PlatformFeatures? _override;

  /// Lets tests turn features on or off.
  @visibleForTesting
  static set debugOverride(PlatformFeatures? features) => _override = features;

  static PlatformFeatures get current {
    final o = _override;
    if (o != null) return o;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => _ios,
      TargetPlatform.android => _android,
      _ => const PlatformFeatures(),
    };
  }
}
