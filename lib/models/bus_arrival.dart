class ArrivalInfo {
  final DateTime estimatedArrival;
  final String load;
  final String feature;
  final String type;

  ArrivalInfo({
    required this.estimatedArrival,
    required this.load,
    required this.feature,
    required this.type,
  });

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
    return ArrivalInfo(
      estimatedArrival: DateTime.parse(json['EstimatedArrival'] as String),
      load: json['Load'] as String,
      feature: json['Feature'] as String,
      type: json['Type'] as String,
    );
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
