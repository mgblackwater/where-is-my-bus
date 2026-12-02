import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import '../core/widget_snapshot.dart';
import '../models/favourite.dart';

/// A small interface over `home_widget`, so tests can fake it.
abstract class HomeWidgetBridge {
  Future<void> save(String key, Object? value);

  /// Asks the system to redraw the widgets.
  Future<void> update();

  /// A widget (or Live Activity) was tapped while the app was running.
  Stream<Uri?> get widgetClicked;

  /// The link that launched the app, if a widget launched it.
  Future<Uri?> initialUri();
}

/// The real bridge: App Group `UserDefaults` on iOS, private
/// `SharedPreferences` on Android.
class HomeWidgetPackageBridge implements HomeWidgetBridge {
  static const String appGroupId = 'group.com.whereismybus.whereIsMyBus';
  static const String iOSWidgetKind = 'BusWidget';

  /// Fully qualified: the Kotlin package differs from the application id.
  static const String androidProvider =
      'com.whereismybus.where_is_my_bus.BusWidgetProvider';

  Future<void> init() => HomeWidget.setAppGroupId(appGroupId);

  @override
  Future<void> save(String key, Object? value) =>
      HomeWidget.saveWidgetData(key, value);

  static const MethodChannel _native = MethodChannel('whereismybus/native');

  @override
  Future<void> update() async {
    try {
      await HomeWidget.updateWidget(
        iOSName: iOSWidgetKind,
        qualifiedAndroidName: androidProvider,
      );
    } catch (_) {
      // No widget is installed yet (or not built for this platform yet).
    }
    try {
      // Siri's list of saved buses and the Control Center control.
      await _native.invokeMethod('favouritesChanged');
    } catch (_) {}
  }

  @override
  Stream<Uri?> get widgetClicked => HomeWidget.widgetClicked;

  @override
  Future<Uri?> initialUri() => HomeWidget.initiallyLaunchedFromHomeWidget();
}

/// Hands the widgets their data. The LTA key is copied at runtime for the
/// native fetchers; it is never logged or committed (spec Global
/// Constraints).
class WidgetService {
  static const String snapshotKey = 'snapshot';
  static const String favouritesKey = 'favourites';
  static const String apiKeyKey = 'lta_api_key';
  static const String controlFavouriteKey = 'control_favourite';

  final HomeWidgetBridge _bridge;
  final String apiKey;

  WidgetService(this._bridge, {required this.apiKey});

  Future<void> publish(WidgetSnapshot snapshot) async {
    await _bridge.save(snapshotKey, snapshot.toJson());
    await _bridge.update();
  }

  /// The saved bus the Control Center control opens (`stop_service`).
  Future<void> setControlFavourite(String favouriteKey) async {
    await _bridge.save(controlFavouriteKey, favouriteKey);
    await _bridge.update();
  }

  /// The key and the favourites (in Home order) for the native fetchers.
  Future<void> publishConfig({
    required String apiKey,
    required List<Favourite> favs,
  }) async {
    await _bridge.save(apiKeyKey, apiKey);
    await _bridge.save(
      favouritesKey,
      jsonEncode([
        for (final f in favs)
          {
            'busStopCode': f.busStopCode,
            'serviceNo': f.serviceNo,
            'title': f.displayName,
          },
      ]),
    );
  }
}
