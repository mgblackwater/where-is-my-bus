import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/widgets/favourite_tile.dart';

void main() {
  final fav = Favourite(
    busStopCode: '44229',
    serviceNo: '961',
    stopDescription: 'Bt Batok Int',
    sortOrder: 0,
  );

  Future<void> pump(WidgetTester tester, {required bool soon}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FavouriteTile(
              favourite: fav,
              isLoaded: true,
              onTap: () {},
              lastBusSoon: soon,
            ),
          ),
        ),
      );

  testWidgets('"Last bus soon" chip shows only when flagged', (tester) async {
    await pump(tester, soon: true);
    expect(find.text('Last bus soon'), findsOneWidget);
    await pump(tester, soon: false);
    expect(find.text('Last bus soon'), findsNothing);
  });
}
