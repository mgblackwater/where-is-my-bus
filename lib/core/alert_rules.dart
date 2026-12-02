import 'package:intl/intl.dart';

import '../models/bus_arrival.dart';
import 'constants.dart';

/// One "remind me" alert for a bus at a stop.
class AlertRequest {
  final String id;
  final String busStopCode;
  final String serviceNo;

  /// The stop name or the favourite's custom name.
  final String title;
  final int thresholdMin;
  final DateTime startedAt;

  const AlertRequest({
    required this.id,
    required this.busStopCode,
    required this.serviceNo,
    required this.title,
    required this.thresholdMin,
    required this.startedAt,
  });

  bool sameBus(AlertRequest o) =>
      o.busStopCode == busStopCode && o.serviceNo == serviceNo;
}

enum AlertPhase { watching, due, arrived, failing, expired }

/// Pure rules for arrival alerts (spec F5); shared later with Android.
class AlertRules {
  const AlertRules._();

  static AlertPhase phase(
    AlertRequest r,
    ArrivalInfo? next, {
    required DateTime now,
    required DateTime? lastOk,
  }) {
    if (!now.isBefore(endAt(r, next))) return AlertPhase.expired;
    if (lastOk == null || now.difference(lastOk) > kLiveActivityStaleAfter) {
      return AlertPhase.failing;
    }
    if (next == null) return AlertPhase.watching;
    final left = next.estimatedArrival.difference(now);
    if (left <= Duration.zero) return AlertPhase.arrived;
    if (left <= Duration(minutes: r.thresholdMin)) return AlertPhase.due;
    return AlertPhase.watching;
  }

  /// ETA minus the threshold, or null when that moment has passed.
  static DateTime? reminderAt(
    AlertRequest r,
    ArrivalInfo next, {
    required DateTime now,
  }) {
    final at = next.estimatedArrival.subtract(
      Duration(minutes: r.thresholdMin),
    );
    return at.isAfter(now) ? at : null;
  }

  /// Already inside the threshold but the bus has not come: remind now.
  static bool notifyNow(
    AlertRequest r,
    ArrivalInfo next, {
    required DateTime now,
  }) =>
      reminderAt(r, next, now: now) == null &&
      next.estimatedArrival.isAfter(now);

  /// "961 should be about 3 min from Bt Batok Int (estimate from 08:12).
  /// Open for the live time."
  static String reminderText(
    AlertRequest r,
    ArrivalInfo next,
    DateTime fetchedAt,
  ) {
    final from = DateFormat('HH:mm').format(fetchedAt);
    final source = next.isLive
        ? 'estimate from $from'
        : 'scheduled time, estimate from $from';
    return '${r.serviceNo} should be about ${r.thresholdMin} min from '
        '${r.title} ($source). Open for the live time.';
  }

  /// The Live Activity is marked stale 3 minutes after the last fetch.
  static DateTime staleDate(DateTime fetchedAt) =>
      fetchedAt.add(kLiveActivityStaleAfter);

  /// The earlier of 5 minutes after the bus is due and 60 minutes after the
  /// alert started.
  static DateTime endAt(AlertRequest r, ArrivalInfo? next) {
    final cap = r.startedAt.add(kAlertMaxDuration);
    if (next == null) return cap;
    final afterDue = next.estimatedArrival.add(kAlertEndAfterDue);
    return afterDue.isBefore(cap) ? afterDue : cap;
  }
}
