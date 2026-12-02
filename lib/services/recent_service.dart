import 'package:hive/hive.dart';

/// The last 5 stops opened from search, newest first (Hive box `recent`).
class RecentService {
  static const int maxRecent = 5;
  static const String _key = 'stop_codes';

  final Box<dynamic> _box;

  RecentService({required Box<dynamic> box}) : _box = box;

  List<String> get codes =>
      ((_box.get(_key) as List?) ?? const []).cast<String>().toList();

  Future<void> add(String busStopCode) async {
    final next = [busStopCode, ...codes.where((c) => c != busStopCode)];
    await _box.put(_key, next.take(maxRecent).toList());
  }

  Future<void> remove(String busStopCode) =>
      _box.put(_key, codes.where((c) => c != busStopCode).toList());

  Future<void> clear() => _box.delete(_key);
}
