import Foundation
#if canImport(ActivityKit)
import ActivityKit
#endif

#if canImport(ActivityKit)
/// The `live_activities` plugin's attributes type. ActivityKit matches
/// activities by this type's name and shape, so it must stay exactly as
/// the plugin defines it. The data itself lives in App Group UserDefaults
/// under "<id>_<key>" (written by lib/services/arrival_alert_service.dart).
@available(iOS 16.1, *)
struct LiveActivitiesAppAttributes: ActivityAttributes, Identifiable {
  public typealias LiveDeliveryData = ContentState

  public struct ContentState: Codable, Hashable {
    var appGroupId: String
  }

  var id = UUID()
}

@available(iOS 16.1, *)
extension LiveActivitiesAppAttributes {
  func prefixedKey(_ key: String) -> String { "\(id)_\(key)" }

  func model(from defaults: UserDefaults?) -> BusActivityModel {
    BusActivityModel.from { key in defaults?.object(forKey: prefixedKey(key)) }
  }
}
#endif

/// What the Live Activity shows, worked out from the alert's data. Kept
/// free of SwiftUI so it can be unit-tested (RunnerTests/ActivityStateTests).
struct BusActivityModel: Equatable {
  let serviceNo: String
  let title: String
  let busStopCode: String
  let eta: Date?
  let live: Bool
  let estimateFrom: String
  /// Get-off alert: "3 stops to Bt Batok Ctrl", and the stops left (-1 = none).
  let alightText: String
  let stopsLeft: Int

  var isAlight: Bool { !alightText.isEmpty }

  static func from(_ value: (String) -> Any?) -> BusActivityModel {
    let etaMs = (value("etaMs") as? NSNumber)?.int64Value ?? 0
    let hasBus = (value("hasBus") as? Bool) ?? ((value("hasBus") as? NSNumber)?.boolValue ?? false)
    return BusActivityModel(
      serviceNo: value("serviceNo") as? String ?? "",
      title: value("title") as? String ?? "",
      busStopCode: value("busStopCode") as? String ?? "",
      eta: hasBus && etaMs > 0 ? Date(timeIntervalSince1970: Double(etaMs) / 1000) : nil,
      live: (value("live") as? Bool) ?? ((value("live") as? NSNumber)?.boolValue ?? false),
      estimateFrom: value("estimateFrom") as? String ?? "",
      alightText: value("alightText") as? String ?? "",
      stopsLeft: (value("stopsLeft") as? NSNumber)?.intValue ?? -1
    )
  }

  var deepLink: URL? {
    busStopCode.isEmpty ? nil : URL(string: "whereismybus://stop/\(busStopCode)")
  }

  /// "live" or "sched", shown next to the countdown.
  var mark: String { live ? "live" : "sched" }

  /// The line under the countdown.
  func detail(isStale: Bool) -> String {
    if isAlight { return isStale ? "Lost location: watch for your stop" : alightText }
    if isStale { return "Tap for live time" }
    if eta == nil { return "No bus right now · estimate from \(estimateFrom)" }
    return "\(mark) · estimate from \(estimateFrom)"
  }

  /// The countdown range, or nil when there is no bus or it is due.
  func countdown(now: Date) -> ClosedRange<Date>? {
    guard let eta, eta > now else { return nil }
    return now...eta
  }

  /// Shown instead of a countdown.
  func fallback(now: Date) -> String {
    if isAlight { return stopsLeft >= 0 ? "\(stopsLeft)" : "–" }
    guard let eta else { return "–" }
    return eta <= now ? "Due" : ""
  }
}
