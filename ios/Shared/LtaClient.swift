import Foundation

/// Fetches bus arrivals from LTA DataMall inside an extension, with the
/// same endpoint and live/scheduled rule as the app. The key is copied
/// into the App Group by the app at runtime; it is never logged.
struct LtaClient {
  static let base = "https://datamall2.mytransport.sg/ltaodataservice/v3/BusArrival"

  struct Bus: Equatable {
    let estimatedArrival: Date
    let live: Bool
  }

  let apiKey: String
  var session: URLSession = .shared

  static func fromSharedStore() -> LtaClient? {
    guard let key = SharedStore.defaults?.string(forKey: SharedStore.apiKeyKey),
          !key.isEmpty else { return nil }
    return LtaClient(apiKey: key)
  }

  /// The next buses of one service at one stop, earliest first.
  func arrivals(stop: String, service: String) async throws -> [Bus] {
    var components = URLComponents(string: Self.base)!
    components.queryItems = [
      URLQueryItem(name: "BusStopCode", value: stop),
      URLQueryItem(name: "ServiceNo", value: service),
    ]
    var request = URLRequest(url: components.url!)
    request.setValue(apiKey, forHTTPHeaderField: "AccountKey")
    request.setValue("application/json", forHTTPHeaderField: "accept")
    request.timeoutInterval = 10
    let (data, response) = try await session.data(for: request)
    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw URLError(.badServerResponse)
    }
    return Self.parse(data, service: service)
  }

  static func parse(_ data: Data, service: String) -> [Bus] {
    guard
      let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      let services = root["Services"] as? [[String: Any]],
      let match = services.first(where: { ($0["ServiceNo"] as? String) == service })
    else { return [] }
    let iso = ISO8601DateFormatter()
    return ["NextBus", "NextBus2", "NextBus3"].compactMap { key in
      guard let bus = match[key] as? [String: Any],
            let time = bus["EstimatedArrival"] as? String, !time.isEmpty,
            let date = iso.date(from: time) else { return nil }
      return Bus(
        estimatedArrival: date,
        live: ArrivalRule.isLive(
          monitored: bus["Monitored"],
          latitude: bus["Latitude"],
          longitude: bus["Longitude"]
        )
      )
    }
  }

  /// Minutes like ArrivalInfo.minutesAway in Dart.
  static func minutes(until date: Date, from now: Date) -> Int {
    let s = Int(date.timeIntervalSince(now))
    return s <= 0 ? 0 : (s + 1) / 60
  }

  /// A fresh snapshot for the first 4 favourites. Throws if any fetch
  /// fails, so the caller keeps the old snapshot, which then goes stale
  /// honestly instead of showing a failed row as "no bus".
  func snapshot(for favourites: [WidgetFavourite], now: Date = Date()) async throws
    -> WidgetSnapshot
  {
    var rows: [WidgetRow] = []
    for fav in favourites.prefix(4) {
      let buses = try await arrivals(stop: fav.busStopCode, service: fav.serviceNo)
      rows.append(Self.row(for: fav, buses: buses, now: now))
    }
    return WidgetSnapshot(fetchedAt: Int64(now.timeIntervalSince1970 * 1000), rows: rows)
  }

  static func row(for fav: WidgetFavourite, buses: [Bus], now: Date) -> WidgetRow {
    let next = Array(buses.prefix(2))
    return WidgetRow(
      busStopCode: fav.busStopCode,
      serviceNo: fav.serviceNo,
      title: fav.title,
      minutes: (0..<2).map {
        $0 < next.count ? minutes(until: next[$0].estimatedArrival, from: now) : nil
      },
      live: (0..<2).map { $0 < next.count ? next[$0].live : false }
    )
  }
}
