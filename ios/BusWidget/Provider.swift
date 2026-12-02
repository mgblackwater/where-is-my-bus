import WidgetKit

struct BusEntry: TimelineEntry {
  let date: Date
  let snapshot: WidgetSnapshot?

  var isStale: Bool { snapshot?.isStale(at: date) ?? true }
}

/// Reads the app's snapshot from the App Group, tries a fresh LTA fetch,
/// and lays out one entry a minute so the countdown moves. Entries more
/// than 5 minutes after the fetch are drawn as stale.
struct Provider: TimelineProvider {
  /// iOS decides the real rate; this asks for a reload every 15 minutes.
  static let reloadEvery: TimeInterval = 15 * 60

  func placeholder(in context: Context) -> BusEntry {
    BusEntry(date: Date(), snapshot: Self.sample)
  }

  func getSnapshot(in context: Context, completion: @escaping (BusEntry) -> Void) {
    if context.isPreview {
      completion(BusEntry(date: Date(), snapshot: SnapshotParser.loadSnapshot() ?? Self.sample))
      return
    }
    completion(BusEntry(date: Date(), snapshot: SnapshotParser.loadSnapshot()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<BusEntry>) -> Void) {
    Task {
      let snapshot = await Self.refreshedSnapshot()
      let now = Date()
      let entries = (0..<15).map { i in
        BusEntry(date: now.addingTimeInterval(Double(i) * 60), snapshot: snapshot)
      }
      completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(Self.reloadEvery))))
    }
  }

  /// A fresh snapshot when LTA answers; otherwise the one already saved.
  static func refreshedSnapshot() async -> WidgetSnapshot? {
    let saved = SnapshotParser.loadSnapshot()
    let favourites = SnapshotParser.loadFavourites()
    guard let client = LtaClient.fromSharedStore(), !favourites.isEmpty else { return saved }
    do {
      let fresh = try await client.snapshot(for: favourites)
      SnapshotParser.save(fresh)
      return fresh
    } catch {
      return saved
    }
  }

  static let sample = WidgetSnapshot(
    fetchedAt: Int64(Date().timeIntervalSince1970 * 1000),
    rows: [
      WidgetRow(busStopCode: "44229", serviceNo: "961", title: "Bt Batok Int",
                minutes: [3, 12], live: [true, false]),
      WidgetRow(busStopCode: "01112", serviceNo: "7", title: "Opp Bugis Stn",
                minutes: [6, 15], live: [true, true]),
    ])
}
