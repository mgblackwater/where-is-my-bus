import 'dart:convert';

import '../models/bus_arrival.dart';
import '../models/favourite.dart';
import 'constants.dart';

/// The most rows any widget size shows (the large Home Screen widget).
const int kWidgetMaxRows = 4;

/// One favourite as the widgets draw it.
class WidgetRow {
  final String busStopCode;
  final String serviceNo;

  /// The favourite's display name.
  final String title;

  /// Minutes to the next 2 buses; null when there is no bus.
  final List<int?> minutes;

  /// Whether each of those times is live (GPS) rather than scheduled.
  final List<bool> live;

  const WidgetRow({
    required this.busStopCode,
    required this.serviceNo,
    required this.title,
    required this.minutes,
    required this.live,
  });

  Map<String, Object?> toMap() => {
    'busStopCode': busStopCode,
    'serviceNo': serviceNo,
    'title': title,
    'minutes': minutes,
    'live': live,
  };

  factory WidgetRow.fromMap(Map<String, dynamic> m) => WidgetRow(
    busStopCode: m['busStopCode'] as String,
    serviceNo: m['serviceNo'] as String,
    title: m['title'] as String,
    minutes: (m['minutes'] as List).map((e) => e as int?).toList(),
    live: (m['live'] as List).map((e) => e as bool).toList(),
  );
}

/// What the app hands the native widgets: rows in favourite order, plus
/// when the times were fetched. The Swift side parses the same JSON
/// (ios/Shared/SnapshotParser.swift, Task 11).
class WidgetSnapshot {
  final DateTime fetchedAt;
  final List<WidgetRow> rows;

  const WidgetSnapshot({required this.fetchedAt, required this.rows});

  /// Older than [kWidgetStaleAfter]: the widget greys out and says
  /// "Tap ↻ for live times".
  bool isStale(DateTime now) => now.difference(fetchedAt) > kWidgetStaleAfter;

  String toJson() => jsonEncode({
    'fetchedAt': fetchedAt.millisecondsSinceEpoch,
    'rows': [for (final r in rows) r.toMap()],
  });

  static WidgetSnapshot fromJson(String json) {
    final m = jsonDecode(json) as Map<String, dynamic>;
    return WidgetSnapshot(
      fetchedAt: DateTime.fromMillisecondsSinceEpoch(m['fetchedAt'] as int),
      rows: [
        for (final r in m['rows'] as List)
          WidgetRow.fromMap(r as Map<String, dynamic>),
      ],
    );
  }

  /// The first [kWidgetMaxRows] favourites, in the order shown on Home.
  static WidgetSnapshot fromFavourites(
    List<Favourite> favourites,
    BusArrival? Function(Favourite) arrivalFor, {
    required DateTime fetchedAt,
    required DateTime now,
  }) {
    WidgetRow row(Favourite f) {
      final a = arrivalFor(f);
      final buses = [a?.nextBus, a?.nextBus2];
      return WidgetRow(
        busStopCode: f.busStopCode,
        serviceNo: f.serviceNo,
        title: f.displayName,
        minutes: [for (final b in buses) b == null ? null : _minutes(b, now)],
        live: [for (final b in buses) b?.isLive ?? false],
      );
    }

    return WidgetSnapshot(
      fetchedAt: fetchedAt,
      rows: [for (final f in favourites.take(kWidgetMaxRows)) row(f)],
    );
  }

  /// Same rounding as [ArrivalInfo.minutesAway], against a given time.
  static int _minutes(ArrivalInfo b, DateTime now) {
    final s = b.estimatedArrival.difference(now).inSeconds;
    return s <= 0 ? 0 : (s + 1) ~/ 60;
  }
}
