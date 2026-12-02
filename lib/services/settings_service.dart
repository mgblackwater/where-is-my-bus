import 'package:hive/hive.dart';

/// Small app settings in the Hive `meta` box (in memory when no box is
/// given, as in tests).
class SettingsService {
  static const String onboardingDoneKey = 'onboarding_done';
  static const String locationPromptKey = 'location_prompt_allowed';

  final Box<dynamic>? _box;
  final Map<String, Object?> _memory = {};

  SettingsService({Box<dynamic>? box}) : _box = box;

  Object? _get(String key) => _box != null ? _box.get(key) : _memory[key];

  Future<void> _put(String key, Object? value) async {
    if (_box != null) {
      await _box.put(key, value);
    } else {
      _memory[key] = value;
    }
  }

  bool get onboardingDone => _get(onboardingDoneKey) == true;

  /// False after "Search instead": the app then never asks for location
  /// until you tap "Use my location".
  bool get locationPromptAllowed => _get(locationPromptKey) as bool? ?? true;

  Future<void> finishOnboarding({required bool useLocation}) async {
    await _put(locationPromptKey, useLocation);
    await _put(onboardingDoneKey, true);
  }

  Future<void> allowLocationPrompt() => _put(locationPromptKey, true);
}
