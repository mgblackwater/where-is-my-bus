import 'package:hive/hive.dart';
import '../core/constants.dart';
import '../models/favourite.dart';

class FavouritesService {
  static const String groupingKey = 'favourites_grouping';

  final Box<Favourite> _box;
  final Box<dynamic>? _settings;

  FavouritesService({required Box<Favourite> box, Box<dynamic>? settingsBox})
    : _box = box,
      _settings = settingsBox;

  /// Show the group that fits the time of day first. On by default.
  bool get grouping => _settings?.get(groupingKey) as bool? ?? true;

  Future<void> setGrouping(bool on) async => _settings?.put(groupingKey, on);

  /// Manual order, then grouped by time of day when [grouping] is on:
  /// the fitting group first, then ungrouped, then the other group.
  List<Favourite> ordered({required DateTime now, required bool grouping}) {
    final manual = all;
    if (!grouping) return manual;
    final first = now.hour < kGroupEveningFromHour
        ? FavGroup.goingOut
        : FavGroup.comingBack;
    int rank(Favourite f) => f.group == first
        ? 0
        : f.group == null
        ? 1
        : 2;
    final indexed = manual.asMap().entries.toList()
      ..sort((a, b) {
        final r = rank(a.value).compareTo(rank(b.value));
        return r != 0 ? r : a.key.compareTo(b.key);
      });
    return indexed.map((e) => e.value).toList();
  }

  /// Trims and keeps at most [kCustomNameMaxLength] characters; empty or
  /// null restores the stop's own name.
  Future<void> rename(String key, String? name) async {
    final fav = _box.get(key);
    if (fav == null) return;
    var trimmed = name?.trim() ?? '';
    if (trimmed.length > kCustomNameMaxLength) {
      trimmed = trimmed.substring(0, kCustomNameMaxLength).trimRight();
    }
    fav.customName = trimmed.isEmpty ? null : trimmed;
    await _box.put(key, fav);
  }

  Future<void> setGroup(String key, FavGroup? group) async {
    final fav = _box.get(key);
    if (fav == null) return;
    fav.group = group;
    await _box.put(key, fav);
  }

  /// Moves one favourite, with `ReorderableListView` index rules
  /// (newIndex counts the item still in place), and saves every sortOrder.
  Future<void> reorder(int oldIndex, int newIndex) async {
    final favs = all;
    if (oldIndex < 0 || oldIndex >= favs.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    newIndex = newIndex.clamp(0, favs.length - 1);
    final moved = favs.removeAt(oldIndex);
    favs.insert(newIndex, moved);
    for (var i = 0; i < favs.length; i++) {
      favs[i].sortOrder = i;
    }
    await _box.putAll({for (final f in favs) f.key: f});
  }

  List<Favourite> get all {
    final favs = _box.values.toList();
    favs.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return favs;
  }

  List<Favourite> topFavourites(int count) {
    final favs = all;
    return favs.take(count).toList();
  }

  bool isFavourite(String busStopCode, String serviceNo) {
    final key = '${busStopCode}_$serviceNo';
    return _box.containsKey(key);
  }

  Future<void> add({
    required String busStopCode,
    required String serviceNo,
    required String stopDescription,
  }) async {
    final key = '${busStopCode}_$serviceNo';
    final fav = Favourite(
      busStopCode: busStopCode,
      serviceNo: serviceNo,
      stopDescription: stopDescription,
      sortOrder: _box.isEmpty
          ? 0
          : _box.values
                    .map((f) => f.sortOrder)
                    .reduce((a, b) => a > b ? a : b) +
                1,
    );
    await _box.put(key, fav);
  }

  Future<void> remove(String busStopCode, String serviceNo) async {
    final key = '${busStopCode}_$serviceNo';
    await _box.delete(key);
  }

  Future<void> toggle({
    required String busStopCode,
    required String serviceNo,
    required String stopDescription,
  }) async {
    if (isFavourite(busStopCode, serviceNo)) {
      await remove(busStopCode, serviceNo);
    } else {
      await add(
        busStopCode: busStopCode,
        serviceNo: serviceNo,
        stopDescription: stopDescription,
      );
    }
  }
}
