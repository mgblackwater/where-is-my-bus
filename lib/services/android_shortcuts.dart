import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/platform_features.dart';
import '../models/favourite.dart';

/// The native side of pinned shortcuts (android/.../ShortcutsChannel.kt).
abstract class ShortcutChannel {
  /// Asks the launcher to pin a shortcut. False when it can't.
  Future<bool> requestPin({
    required String stopCode,
    required String serviceNo,
    required String label,
  });
}

class MethodShortcutChannel implements ShortcutChannel {
  static const MethodChannel _channel = MethodChannel('whereismybus/shortcuts');

  @override
  Future<bool> requestPin({
    required String stopCode,
    required String serviceNo,
    required String label,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('requestPin', {
            'stopCode': stopCode,
            'serviceNo': serviceNo,
            'label': label,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }
}

enum PinResult { requested, unsupported, unavailable }

/// "Add to home screen" for a saved bus (Android, spec F4).
class AndroidShortcuts {
  /// Launchers show about this many characters of a shortcut's label.
  static const int maxLabel = 25;
  static const String unsupportedMessage =
      "Your home screen doesn't support pinned shortcuts.";

  final ShortcutChannel _channel;

  AndroidShortcuts(this._channel);

  bool get available => PlatformFeatures.current.pinShortcut;

  /// "961 · To work", shortened with … to fit.
  static String label(Favourite f) {
    final full = '${f.serviceNo} · ${f.displayName}';
    if (full.length <= maxLabel) return full;
    return '${full.substring(0, maxLabel - 1).trimRight()}…';
  }

  Future<PinResult> pin(Favourite f) async {
    if (!available) return PinResult.unavailable;
    final ok = await _channel.requestPin(
      stopCode: f.busStopCode,
      serviceNo: f.serviceNo,
      label: label(f),
    );
    return ok ? PinResult.requested : PinResult.unsupported;
  }
}

/// The shortcuts service, when the app provides one (tests may not).
AndroidShortcuts? shortcutsOf(BuildContext context) {
  try {
    return Provider.of<AndroidShortcuts>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}
