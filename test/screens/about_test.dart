import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:where_is_my_bus/screens/about_screen.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Where Is My Bus SG',
      packageName: 'com.whereismybus.whereIsMyBus',
      version: '2.0.0',
      buildNumber: '7',
      buildSignature: '',
    );
  });

  testWidgets(
    'About shows LTA and OneMap attributions, "Not an LTA app" and the privacy link',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
      await tester.pumpAndSettle();

      expect(find.textContaining('Free, no ads, no tracking'), findsOneWidget);
      expect(find.textContaining('LTA DataMall'), findsWidgets);
      expect(find.textContaining('OneMap'), findsWidgets);
      expect(find.textContaining('Not an LTA app'), findsOneWidget);
      expect(find.text('Privacy policy'), findsOneWidget);
      expect(find.text('Send feedback'), findsOneWidget);
      expect(find.textContaining('2.0.0'), findsOneWidget);
    },
  );
}
