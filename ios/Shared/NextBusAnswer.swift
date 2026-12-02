import Foundation

/// What Siri and Shortcuts say for "When's my bus?". Same live/scheduled
/// rule as the app (LtaClient), so a scheduled time is never called live.
enum NextBusAnswer {
  static let noFavourites = "Save a bus in Where Is My Bus first, then ask again."
  static let failed = "Couldn't get live times. Open the app to try again."

  static func answer(
    for fav: WidgetFavourite,
    now: Date = Date(),
    fetch: (String, String) async throws -> [LtaClient.Bus]
  ) async -> String {
    do {
      let buses = try await fetch(fav.busStopCode, fav.serviceNo)
      return text(for: fav, buses: buses, now: now)
    } catch {
      return failed
    }
  }

  static func text(for fav: WidgetFavourite, buses: [LtaClient.Bus], now: Date) -> String {
    let next = buses.filter { $0.estimatedArrival.timeIntervalSince(now) > -60 }
    guard let first = next.first else {
      return "No \(fav.serviceNo) bus is due at \(fav.title) right now."
    }
    var s = "\(fav.serviceNo) at \(fav.title): \(phrase(first, now: now))."
    if next.count > 1 {
      s += " Then \(phrase(next[1], now: now))."
    }
    return s
  }

  private static func phrase(_ bus: LtaClient.Bus, now: Date) -> String {
    let m = LtaClient.minutes(until: bus.estimatedArrival, from: now)
    let time = m == 0 ? "arriving now" : (m == 1 ? "1 minute" : "\(m) minutes")
    return "\(time), \(bus.live ? "live" : "scheduled")"
  }
}
