import '../core/constants.dart';
import '../core/geo.dart';
import '../models/bus_stop.dart';

enum SearchKind { stop, service }

class SearchResult {
  final SearchKind kind;
  final BusStop? stop;
  final String? serviceNo;
  final double? distanceM;

  const SearchResult.stop(BusStop this.stop, {this.distanceM})
    : kind = SearchKind.stop,
      serviceNo = null;

  const SearchResult.service(String this.serviceNo)
    : kind = SearchKind.service,
      stop = null,
      distanceM = null;
}

/// On-device search over the cached stop list and service numbers (spec F1).
class SearchService {
  final List<BusStop> Function() _stops;
  final List<String> Function() _services;

  List<BusStop>? _indexedFrom;
  List<_IndexedStop> _index = const [];

  SearchService({
    required List<BusStop> Function() stops,
    required List<String> Function() services,
  }) : _stops = stops,
       _services = services;

  /// Short forms match both ways; each maps to one canonical token.
  static const Map<String, String> _canonical = {
    'block': 'blk',
    'opposite': 'opp',
    'station': 'stn',
    'centre': 'ctr',
    'center': 'ctr',
    'ctrl': 'ctr',
    'interchange': 'int',
    'bukit': 'bt',
    'jalan': 'jln',
    'avenue': 'ave',
    'street': 'st',
    'road': 'rd',
  };

  static final RegExp _nonWord = RegExp(r'[^a-z0-9]+');
  static final RegExp _serviceLike = RegExp(r'^[a-z]{0,3}\d{1,4}[a-z]?$');
  static final RegExp _digits = RegExp(r'^\d+$');

  /// Lowercase, strip punctuation, and map short forms to one spelling.
  static String normalise(String s) => _tokens(s).join(' ');

  static List<String> _tokens(String s) => s
      .toLowerCase()
      .split(_nonWord)
      .where((t) => t.isNotEmpty)
      .map((t) => _canonical[t] ?? t)
      .toList();

  List<SearchResult> search(String query, {double? lat, double? lng}) {
    final tokens = _tokens(query);
    if (tokens.isEmpty) return const [];
    final compact = tokens.join();
    final isDigits = _digits.hasMatch(compact);

    final services = _serviceLike.hasMatch(compact)
        ? _matchServices(compact)
        : const <SearchResult>[];
    final stops = _matchStops(tokens, compact, isDigits, lat, lng);

    final servicesFirst = isDigits && compact.length <= 4;
    final all = servicesFirst
        ? [...services, ...stops]
        : [...stops, ...services];
    return all.take(kSearchMaxResults).toList();
  }

  List<SearchResult> _matchServices(String compact) {
    final exact = <String>[];
    final prefix = <String>[];
    for (final no in _services()) {
      final n = no.toLowerCase();
      if (n == compact) {
        exact.add(no);
      } else if (n.startsWith(compact)) {
        prefix.add(no);
      }
    }
    return [...exact, ...prefix].map(SearchResult.service).toList();
  }

  List<SearchResult> _matchStops(
    List<String> tokens,
    String compact,
    bool isDigits,
    double? lat,
    double? lng,
  ) {
    final ranked = <(int, SearchResult)>[];
    for (final s in _indexed()) {
      int rank;
      if (isDigits && s.stop.busStopCode == compact) {
        rank = 0;
      } else if (isDigits && s.stop.busStopCode.startsWith(compact)) {
        rank = 1;
      } else if (tokens.every((t) => s.tokens.any((w) => w.startsWith(t)))) {
        rank = 2;
      } else {
        continue;
      }
      final d = lat != null && lng != null
          ? distanceMeters(lat, lng, s.stop.latitude, s.stop.longitude)
          : null;
      ranked.add((rank, SearchResult.stop(s.stop, distanceM: d)));
    }
    ranked.sort((a, b) {
      final r = a.$1.compareTo(b.$1);
      if (r != 0) return r;
      final da = a.$2.distanceM;
      final db = b.$2.distanceM;
      if (da != null && db != null && da != db) return da.compareTo(db);
      return a.$2.stop!.busStopCode.compareTo(b.$2.stop!.busStopCode);
    });
    return ranked.map((e) => e.$2).toList();
  }

  List<_IndexedStop> _indexed() {
    final stops = _stops();
    final same =
        identical(stops, _indexedFrom) ||
        (_indexedFrom != null &&
            stops.length == _indexedFrom!.length &&
            (stops.isEmpty ||
                identical(stops.first, _indexedFrom!.first) &&
                    identical(stops.last, _indexedFrom!.last)));
    if (!same) {
      _indexedFrom = stops;
      _index = [
        for (final s in stops)
          _IndexedStop(s, _tokens('${s.description} ${s.roadName}')),
      ];
    }
    return _index;
  }
}

class _IndexedStop {
  final BusStop stop;
  final List<String> tokens;
  const _IndexedStop(this.stop, this.tokens);
}
