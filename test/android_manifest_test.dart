import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the Android manifest (Review Focus 5: no background location).
void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  test('has the INTERNET permission', () {
    expect(manifest, contains('android.permission.INTERNET'));
  });

  test('label is Where Is My Bus SG', () {
    expect(manifest, contains('android:label="Where Is My Bus SG"'));
  });

  test('never asks for background location', () {
    expect(manifest, isNot(contains('ACCESS_BACKGROUND_LOCATION')));
  });

  test('predictive back is enabled', () {
    expect(manifest, contains('android:enableOnBackInvokedCallback="true"'));
  });

  test('declares the home-screen widget', () {
    expect(manifest, contains('android:name=".BusWidgetProvider"'));
    expect(manifest, contains('@xml/bus_widget_info'));
  });

  test('declares the quick-settings tile', () {
    expect(manifest, contains('android:name=".NextBusTileService"'));
    expect(manifest, contains('android.permission.BIND_QUICK_SETTINGS_TILE'));
  });

  test('adaptive launcher icon exists', () {
    expect(
      File(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      ).existsSync(),
      isTrue,
    );
  });
}
