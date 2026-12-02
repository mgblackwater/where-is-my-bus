import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/app.dart';
import 'package:where_is_my_bus/models/favourite.dart';

void main() {
  test('quick action title uses displayName', () {
    final fav = Favourite(
      busStopCode: '44229',
      serviceNo: '961',
      stopDescription: 'Bt Batok Int',
      sortOrder: 0,
    );
    expect(quickActionTitle(fav), '961 @ Bt Batok Int');
    fav.customName = 'Home';
    expect(quickActionTitle(fav), '961 @ Home');
  });
}
