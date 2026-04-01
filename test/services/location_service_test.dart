import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/services/location_service.dart';

void main() {
  group('LocationService', () {
    test('creates without error', () {
      final service = LocationService();
      expect(service, isNotNull);
    });
  });
}
