import Foundation

/// Shared by the app's widget extension (and later the Live Activity and
/// App Intents). Mirrors lib/core/widget_snapshot.dart and
/// lib/services/widget_service.dart; keep the keys and rules in step.
enum SharedStore {
  static let appGroupId = "group.com.whereismybus.whereIsMyBus"
  static let snapshotKey = "snapshot"
  static let favouritesKey = "favourites"
  static let apiKeyKey = "lta_api_key"
  /// The saved bus the Control Center control opens (set in Settings).
  static let controlFavouriteKey = "control_favourite"

  /// lib/core/constants.dart kWidgetStaleAfter.
  static let staleAfter: TimeInterval = 5 * 60

  static var defaults: UserDefaults? { UserDefaults(suiteName: appGroupId) }
}

struct WidgetRow: Codable, Equatable, Identifiable {
  let busStopCode: String
  let serviceNo: String
  let title: String
  /// Minutes to the next 2 buses at fetch time; nil means no bus.
  let minutes: [Int?]
  /// Whether each time is live (GPS) rather than scheduled.
  let live: [Bool]

  var id: String { "\(busStopCode)_\(serviceNo)" }
}

struct WidgetSnapshot: Codable, Equatable {
  /// Milliseconds since 1970, as Dart writes it.
  let fetchedAt: Int64
  let rows: [WidgetRow]

  var fetchedDate: Date { Date(timeIntervalSince1970: Double(fetchedAt) / 1000) }

  func isStale(at now: Date) -> Bool {
    now.timeIntervalSince(fetchedDate) > SharedStore.staleAfter
  }

  /// Minutes still to go at [date], counting down from the fetch time.
  func minutes(of row: WidgetRow, index: Int, at date: Date) -> Int? {
    guard index < row.minutes.count, let m = row.minutes[index] else { return nil }
    let elapsed = Int(date.timeIntervalSince(fetchedDate) / 60)
    return max(0, m - elapsed)
  }
}

struct WidgetFavourite: Codable, Equatable {
  let busStopCode: String
  let serviceNo: String
  let title: String
}

enum SnapshotParser {
  static func snapshot(from json: String?) -> WidgetSnapshot? {
    guard let data = json?.data(using: .utf8) else { return nil }
    return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
  }

  static func favourites(from json: String?) -> [WidgetFavourite] {
    guard let data = json?.data(using: .utf8) else { return [] }
    return (try? JSONDecoder().decode([WidgetFavourite].self, from: data)) ?? []
  }

  static func encode(_ snapshot: WidgetSnapshot) -> String? {
    guard let data = try? JSONEncoder().encode(snapshot) else { return nil }
    return String(data: data, encoding: .utf8)
  }

  static func loadSnapshot() -> WidgetSnapshot? {
    snapshot(from: SharedStore.defaults?.string(forKey: SharedStore.snapshotKey))
  }

  static func loadFavourites() -> [WidgetFavourite] {
    favourites(from: SharedStore.defaults?.string(forKey: SharedStore.favouritesKey))
  }

  static func save(_ snapshot: WidgetSnapshot) {
    guard let json = encode(snapshot) else { return }
    SharedStore.defaults?.set(json, forKey: SharedStore.snapshotKey)
  }
}

/// The honest-ETA rule from lib/models/bus_arrival.dart: a time is live
/// only when LTA says Monitored == 1 and the bus has a real position.
/// Empty, unparsable or 0 coordinates count as scheduled.
enum ArrivalRule {
  static func coordinate(_ value: Any?) -> Double? {
    let n: Double?
    if let d = value as? Double {
      n = d
    } else if let i = value as? Int {
      n = Double(i)
    } else if let s = value as? String {
      n = Double(s.trimmingCharacters(in: .whitespaces))
    } else {
      n = nil
    }
    guard let v = n, v != 0, !v.isNaN else { return nil }
    return v
  }

  static func isLive(monitored: Any?, latitude: Any?, longitude: Any?) -> Bool {
    let m: Int?
    if let i = monitored as? Int {
      m = i
    } else if let s = monitored as? String {
      m = Int(s)
    } else {
      m = nil
    }
    return m == 1 && coordinate(latitude) != nil && coordinate(longitude) != nil
  }
}
