import '../models/bus_route_stop.dart';

/// LTA timetables come in three day types.
enum DayType { weekday, saturday, sunday }

/// A bus service day runs past midnight: times before this hour belong to
/// the day before (a 00:30 last bus is Saturday night's, not Sunday's).
const int kServiceDayStartHour = 4;

/// "Last bus soon" shows when the last bus is this close.
const Duration kLastBusSoon = Duration(minutes: 30);

/// The phone's time as Singapore wall-clock time (UTC+8, no DST), so the
/// timetable is right even when the phone is set to another zone.
DateTime sgTime(DateTime instant) {
  final sg = instant.toUtc().add(const Duration(hours: 8));
  return DateTime(sg.year, sg.month, sg.day, sg.hour, sg.minute, sg.second);
}

DateTime _serviceDay(DateTime sgNow) {
  final date = DateTime(sgNow.year, sgNow.month, sgNow.day);
  return sgNow.hour < kServiceDayStartHour
      ? DateTime(date.year, date.month, date.day - 1)
      : date;
}

/// The day type of the service day [sgNow] falls in.
///
/// Known gap: public holidays use Sunday times in LTA's data, but the app
/// has no holiday list yet, so a public holiday is treated by its weekday.
DayType dayTypeOf(DateTime sgNow) => switch (_serviceDay(sgNow).weekday) {
  DateTime.saturday => DayType.saturday,
  DateTime.sunday => DayType.sunday,
  _ => DayType.weekday,
};

/// (first, last) as LTA writes them: 'HHmm' or '-'.
(String, String) timesFor(BusRouteStop r, DayType day) => switch (day) {
  DayType.weekday => (r.wdFirst, r.wdLast),
  DayType.saturday => (r.satFirst, r.satLast),
  DayType.sunday => (r.sunFirst, r.sunLast),
};

DateTime? _at(String hhmm, DateTime serviceDay) {
  final t = hhmm.trim();
  if (t.length != 4) return null;
  final h = int.tryParse(t.substring(0, 2));
  final m = int.tryParse(t.substring(2));
  if (h == null || m == null || h > 23 || m > 59) return null;
  final dayOffset = h < kServiceDayStartHour ? 1 : 0;
  return DateTime(
    serviceDay.year,
    serviceDay.month,
    serviceDay.day + dayOffset,
    h,
    m,
  );
}

DateTime? firstBusToday(BusRouteStop r, DateTime sgNow) =>
    _at(timesFor(r, dayTypeOf(sgNow)).$1, _serviceDay(sgNow));

/// Today's last bus at this stop, or null when there is no service.
/// A time after midnight (e.g. 0030) belongs to the service day that
/// started the day before.
DateTime? lastBusToday(BusRouteStop r, DateTime sgNow) =>
    _at(timesFor(r, dayTypeOf(sgNow)).$2, _serviceDay(sgNow));

/// True when today's last bus is still to come and within 30 minutes.
bool lastBusSoon(BusRouteStop r, DateTime sgNow) {
  final last = lastBusToday(r, sgNow);
  if (last == null || last.isBefore(sgNow)) return false;
  return last.difference(sgNow) <= kLastBusSoon;
}

/// '0530' → '05:30'; '-' or anything unreadable → 'No service'.
String formatHhmm(String hhmm) {
  final t = hhmm.trim();
  if (t.length != 4 || int.tryParse(t) == null) return 'No service';
  return '${t.substring(0, 2)}:${t.substring(2)}';
}
