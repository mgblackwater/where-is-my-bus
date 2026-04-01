import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/models/favourite.dart';

void main() {
  group('Favourite', () {
    test('creates with required fields', () {
      final fav = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 0,
      );

      expect(fav.busStopCode, '44229');
      expect(fav.serviceNo, '961');
      expect(fav.stopDescription, 'Bt Batok Ctrl');
      expect(fav.sortOrder, 0);
    });

    test('key generates unique identifier', () {
      final fav = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 0,
      );

      expect(fav.key, '44229_961');
    });

    test('two favourites with same stop and service have same key', () {
      final fav1 = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 0,
      );
      final fav2 = Favourite(
        busStopCode: '44229',
        serviceNo: '961',
        stopDescription: 'Bt Batok Ctrl',
        sortOrder: 1,
      );

      expect(fav1.key, fav2.key);
    });
  });
}
