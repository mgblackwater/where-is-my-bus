import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants.dart';

/// A background location session for one get-off alert, faked in tests.
abstract class LocationSession {
  /// While-in-use permission only. "Always" is never asked for.
  Future<bool> requestWhileInUse();

  /// Starts position updates (with the blue indicator on iOS).
  Stream<LatLng> start();

  Future<void> stop();
}

/// The real session: geolocator with background updates allowed and the
/// indicator shown. On iOS 17+ it also holds a CLBackgroundActivitySession
/// (ios/Runner/NativeBridge.swift) so updates keep coming while locked.
/// iOS ends standard location updates when the app is force-quit, so no
/// session outlives the app.
class GeolocatorLocationSession implements LocationSession {
  static const MethodChannel _native = MethodChannel('whereismybus/native');
  StreamSubscription<Position>? _sub;
  StreamController<LatLng>? _out;

  @override
  Future<bool> requestWhileInUse() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    return p == LocationPermission.whileInUse || p == LocationPermission.always;
  }

  LocationSettings get _settings {
    if (Platform.isIOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.best,
        activityType: ActivityType.otherNavigation,
        distanceFilter: 25,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      );
    }
    if (Platform.isAndroid) {
      // A location foreground service (geolocator's, type "location"),
      // started from the visible Route screen with while-in-use permission.
      // It stops with the stream, and with the app.
      return AndroidSettings(
        accuracy: LocationAccuracy.medium, // balanced power
        distanceFilter: 25,
        intervalDuration: kAlightFixInterval,
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Get-off alert',
          notificationText: 'Watching for your stop. Tap to open.',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 25,
    );
  }

  @override
  Stream<LatLng> start() {
    stop();
    final out = StreamController<LatLng>();
    _out = out;
    if (Platform.isIOS) {
      _native.invokeMethod('startBackgroundActivity').catchError((Object _) {});
    }
    _sub = Geolocator.getPositionStream(locationSettings: _settings).listen(
      (p) => out.add(LatLng(p.latitude, p.longitude)),
      onError: (Object _) {},
    );
    return out.stream;
  }

  @override
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    await _out?.close();
    _out = null;
    if (Platform.isIOS) {
      await _native
          .invokeMethod('stopBackgroundActivity')
          .catchError((Object _) {});
    }
  }

  /// How often the alert checks for a lost fix between updates.
  static const Duration checkEvery = kAlightFixInterval;
}
