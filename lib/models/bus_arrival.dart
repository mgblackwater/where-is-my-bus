class ArrivalInfo {
  final DateTime estimatedArrival;
  final String load;
  final String feature;
  final String type;

  /// True when LTA says the estimate comes from the bus's live GPS
  /// (`Monitored == 1`); false when it comes from the schedule.
  final bool monitored;

  /// The bus's position; null when LTA sends it missing, empty or `0`.
  final double? lat;
  final double? lng;

  ArrivalInfo({
    required this.estimatedArrival,
    required this.load,
    required this.feature,
    required this.type,
    this.monitored = false,
    this.lat,
    this.lng,
  });

  /// Live only when monitored and the bus has a real position. A "live"
  /// time at 0,0 is a ghost and counts as scheduled (spec F2).
  bool get isLive => monitored && lat != null && lng != null;

  /// Wheelchair-accessible bus.
  bool get wheelchair => feature == 'WAB';

  /// Returns how many whole minutes until the bus arrives.
  /// Returns 0 if the bus is arriving now or has already passed.
  /// Adds a 1-second tolerance to handle minor timing differences
  /// between when the arrival time is set and when this getter is read.
  int get minutesAway {
    final diff = estimatedArrival.difference(DateTime.now()).inSeconds;
    if (diff <= 0) return 0;
    return (diff + 1) ~/ 60;
  }

  /// Returns 'Arr' when the bus is arriving (0 minutes away),
  /// otherwise returns 'n min'.
  String get displayText {
    final mins = minutesAway;
    return mins == 0 ? 'Arr' : '$mins min';
  }

  /// Returns a short label for the bus type (e.g. 'SD', 'DD', 'BD').
  String get typeShort {
    switch (type) {
      case 'SD':
        return 'SD';
      case 'DD':
        return 'DD';
      case 'BD':
        return 'BD';
      default:
        return type;
    }
  }

  /// Returns a human-readable description of the passenger load.
  String get loadDescription {
    switch (load) {
      case 'SEA':
        return 'Seats available';
      case 'SDA':
        return 'Standing available';
      case 'LSD':
        return 'Limited standing';
      default:
        return load;
    }
  }

  factory ArrivalInfo.fromJson(Map<String, dynamic> json) {
    final lat = _coordinate(json['Latitude']);
    final lng = _coordinate(json['Longitude']);
    final bothKnown = lat != null && lng != null;
    return ArrivalInfo(
      estimatedArrival: DateTime.parse(json['EstimatedArrival'] as String),
      load: json['Load'] as String? ?? '',
      feature: json['Feature'] as String? ?? '',
      type: json['Type'] as String? ?? '',
      monitored: _asNum(json['Monitored']) == 1,
      lat: bothKnown ? lat : null,
      lng: bothKnown ? lng : null,
    );
  }

  static num? _asNum(Object? v) =>
      v is num ? v : (v is String ? num.tryParse(v.trim()) : null);

  /// LTA sends coordinates as strings; empty, unparsable or 0 means unknown.
  static double? _coordinate(Object? v) {
    final n = _asNum(v)?.toDouble();
    if (n == null || n == 0 || n.isNaN) return null;
    return n;
  }
}

class BusArrival {
  final String serviceNo;
  final String operator;
  final ArrivalInfo? nextBus;
  final ArrivalInfo? nextBus2;
  final ArrivalInfo? nextBus3;

  BusArrival({
    required this.serviceNo,
    required this.operator,
    this.nextBus,
    this.nextBus2,
    this.nextBus3,
  });

  factory BusArrival.fromJson(Map<String, dynamic> json) {
    return BusArrival(
      serviceNo: json['ServiceNo'] as String,
      operator: json['Operator'] as String,
      nextBus: _parseArrivalInfo(json['NextBus'] as Map<String, dynamic>?),
      nextBus2: _parseArrivalInfo(json['NextBus2'] as Map<String, dynamic>?),
      nextBus3: _parseArrivalInfo(json['NextBus3'] as Map<String, dynamic>?),
    );
  }

  static ArrivalInfo? _parseArrivalInfo(Map<String, dynamic>? json) {
    if (json == null) return null;
    final arrival = json['EstimatedArrival'] as String;
    if (arrival.isEmpty) return null;
    return ArrivalInfo.fromJson(json);
  }
}
