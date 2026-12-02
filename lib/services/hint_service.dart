import 'package:hive/hive.dart';

/// One-time hints, remembered in the Hive `meta` box (or in memory when no
/// box is given, as in tests).
class HintService {
  static const String schedHint = 'hint_sched_shown';

  final Box<dynamic>? _box;
  final Set<String> _shown = {};

  HintService({Box<dynamic>? box}) : _box = box;

  bool shouldShow(String key) =>
      !_shown.contains(key) && _box?.get(key) != true;

  void markShown(String key) {
    _shown.add(key);
    _box?.put(key, true);
  }
}
