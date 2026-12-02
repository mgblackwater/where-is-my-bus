import 'package:flutter/services.dart';
import 'package:live_activities/live_activities.dart';

/// A small interface over `live_activities` (ActivityKit), faked in tests.
abstract class LiveActivityBridge {
  Future<bool> areEnabled();
  Future<String?> start(
    String id,
    Map<String, dynamic> data, {
    required DateTime staleDate,
  });
  Future<void> update(
    String activityId,
    Map<String, dynamic> data, {
    required DateTime staleDate,
  });
  Future<void> end(String activityId);
}

/// The real bridge. The plugin sets a stale date only when it creates an
/// activity, so after every update a small native call
/// (ios/Runner/NativeBridge.swift) moves the stale date to 3 minutes after
/// that fetch.
class LiveActivitiesPluginBridge implements LiveActivityBridge {
  static const MethodChannel _native = MethodChannel('whereismybus/native');
  final LiveActivities _plugin = LiveActivities();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.init(
      appGroupId: 'group.com.whereismybus.whereIsMyBus',
      urlScheme: 'whereismybus',
    );
    _ready = true;
  }

  Future<void> _setStale(String activityId, DateTime staleDate) async {
    try {
      await _native.invokeMethod('setActivityStaleDate', {
        'activityId': activityId,
        'staleDateMs': staleDate.millisecondsSinceEpoch,
      });
    } catch (_) {}
  }

  @override
  Future<bool> areEnabled() async {
    try {
      await _init();
      return await _plugin.areActivitiesEnabled();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> start(
    String id,
    Map<String, dynamic> data, {
    required DateTime staleDate,
  }) async {
    await _init();
    final activityId = await _plugin.createActivity(
      id,
      data,
      // A force-quit app cannot end it later, so let it go with the app.
      removeWhenAppIsKilled: true,
      iOSEnableRemoteUpdates: false,
    );
    if (activityId != null) await _setStale(activityId, staleDate);
    return activityId;
  }

  @override
  Future<void> update(
    String activityId,
    Map<String, dynamic> data, {
    required DateTime staleDate,
  }) async {
    await _init();
    await _plugin.updateActivity(activityId, data);
    await _setStale(activityId, staleDate);
  }

  @override
  Future<void> end(String activityId) async {
    await _init();
    await _plugin.endActivity(activityId);
  }
}
