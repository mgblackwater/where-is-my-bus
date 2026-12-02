import 'package:flutter_test/flutter_test.dart';
import 'package:where_is_my_bus/core/platform_features.dart';
import 'package:where_is_my_bus/models/favourite.dart';
import 'package:where_is_my_bus/services/android_shortcuts.dart';

class FakeShortcutChannel implements ShortcutChannel {
  bool supported = true;
  final List<Map<String, String>> pins = [];

  @override
  Future<bool> requestPin({
    required String stopCode,
    required String serviceNo,
    required String label,
  }) async {
    pins.add({'stopCode': stopCode, 'serviceNo': serviceNo, 'label': label});
    return supported;
  }
}

Favourite _fav({String? name}) => Favourite(
  busStopCode: '43009',
  serviceNo: '961',
  stopDescription: 'Bt Batok Int',
  sortOrder: 0,
  customName: name,
);

void main() {
  tearDown(() => PlatformFeatures.debugOverride = null);

  test('pin request sends code, title and service on Android', () async {
    PlatformFeatures.debugOverride = const PlatformFeatures(pinShortcut: true);
    final channel = FakeShortcutChannel();
    final shortcuts = AndroidShortcuts(channel);
    expect(shortcuts.available, isTrue);

    expect(await shortcuts.pin(_fav(name: 'To work')), PinResult.requested);
    expect(channel.pins.single, {
      'stopCode': '43009',
      'serviceNo': '961',
      'label': '961 · To work',
    });
  });

  test('pin hidden when PlatformFeatures.pinShortcut is false', () async {
    PlatformFeatures.debugOverride = const PlatformFeatures();
    final channel = FakeShortcutChannel();
    final shortcuts = AndroidShortcuts(channel);
    expect(shortcuts.available, isFalse);
    expect(await shortcuts.pin(_fav()), PinResult.unavailable);
    expect(channel.pins, isEmpty);
  });

  test("launcher without pinning says it isn't supported", () async {
    PlatformFeatures.debugOverride = const PlatformFeatures(pinShortcut: true);
    final channel = FakeShortcutChannel()..supported = false;
    expect(await AndroidShortcuts(channel).pin(_fav()), PinResult.unsupported);
    expect(
      AndroidShortcuts.unsupportedMessage,
      "Your home screen doesn't support pinned shortcuts.",
    );
  });

  test('long labels are shortened to fit', () {
    expect(AndroidShortcuts.label(_fav()), '961 · Bt Batok Int');
    final long = AndroidShortcuts.label(
      _fav(name: 'Opposite the very long name of a stop'),
    );
    expect(long.length, lessThanOrEqualTo(AndroidShortcuts.maxLabel));
    expect(long, startsWith('961 · Opposite'));
    expect(long, endsWith('…'));
  });
}
