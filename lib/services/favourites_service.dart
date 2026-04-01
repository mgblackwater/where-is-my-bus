import 'package:hive/hive.dart';
import '../models/favourite.dart';

class FavouritesService {
  final Box<Favourite> _box;

  FavouritesService({required Box<Favourite> box}) : _box = box;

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
      sortOrder: _box.length,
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
