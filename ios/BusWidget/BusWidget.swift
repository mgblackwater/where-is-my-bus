import SwiftUI
import WidgetKit

@main
struct BusWidgetBundle: WidgetBundle {
  var body: some Widget {
    BusWidget()
    // Needs iOS 16.2 for the stale state; on 16.1 the reminder still works.
    if #available(iOS 16.2, *) {
      BusLiveActivity()
    }
    if #available(iOS 18.0, *) {
      NextBusControl()
    }
  }
}

struct BusWidget: Widget {
  /// Matches HomeWidgetPackageBridge.iOSWidgetKind in Dart.
  static let kind = "BusWidget"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: Self.kind, provider: Provider()) { entry in
      BusWidgetView(entry: entry)
    }
    .configurationDisplayName("My buses")
    .description("Your saved buses and their next arrivals.")
    .supportedFamilies([
      .systemSmall, .systemMedium, .systemLarge,
      .accessoryRectangular, .accessoryInline,
    ])
  }
}

enum Links {
  static func stop(_ code: String) -> URL {
    URL(string: "whereismybus://stop/\(code)?homeWidget")!
  }
  /// iOS 16 has no in-widget buttons: ↻ opens the app, which refreshes.
  static let app = URL(string: "whereismybus://home?homeWidget")!
}

struct BusWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: BusEntry

  private var rowLimit: Int {
    switch family {
    case .systemLarge: return 4
    case .systemMedium: return 2
    default: return 1
    }
  }

  var body: some View {
    content
      .widgetBackground()
  }

  @ViewBuilder private var content: some View {
    switch family {
    case .accessoryInline:
      InlineView(entry: entry)
    case .accessoryRectangular:
      RectangularView(entry: entry)
    default:
      HomeView(entry: entry, rowLimit: rowLimit, compact: family == .systemSmall)
    }
  }
}

// MARK: - Home Screen (and StandBy, which uses small)

struct HomeView: View {
  let entry: BusEntry
  let rowLimit: Int
  let compact: Bool

  var body: some View {
    if let snap = entry.snapshot, !snap.rows.isEmpty {
      VStack(alignment: .leading, spacing: compact ? 4 : 6) {
        ForEach(Array(snap.rows.prefix(rowLimit))) { row in
          Link(destination: Links.stop(row.busStopCode)) {
            RowView(row: row, snapshot: snap, date: entry.date, stale: entry.isStale, compact: compact)
          }
        }
        Spacer(minLength: 0)
        FooterView(entry: entry, snapshot: snap)
      }
      // A small widget (and StandBy) has one tap target: the first stop.
      .widgetURL(compact ? snap.rows.first.map { Links.stop($0.busStopCode) } : nil)
    } else {
      EmptyStateView()
    }
  }
}

struct RowView: View {
  let row: WidgetRow
  let snapshot: WidgetSnapshot
  let date: Date
  let stale: Bool
  let compact: Bool

  var body: some View {
    HStack(alignment: .center, spacing: 8) {
      Text(row.serviceNo)
        .font(.system(compact ? .subheadline : .headline, design: .rounded).weight(.bold))
        .minimumScaleFactor(0.6)
        .lineLimit(1)
        .foregroundStyle(.white)
        .frame(width: compact ? 40 : 48, height: compact ? 28 : 32)
        .background(RoundedRectangle(cornerRadius: 7).fill(Color.blue))
      VStack(alignment: .leading, spacing: 1) {
        Text(row.title).font(.caption).lineLimit(1)
        HStack(spacing: 8) {
          TimeText(minutes: snapshot.minutes(of: row, index: 0, at: date),
                   live: row.live.first ?? false, stale: stale)
          if !compact {
            TimeText(minutes: snapshot.minutes(of: row, index: 1, at: date),
                     live: row.live.count > 1 ? row.live[1] : false, stale: stale)
          }
        }
      }
    }
  }
}

/// "3 min" (live), "12 min sched" with a clock (scheduled), grey if stale.
struct TimeText: View {
  let minutes: Int?
  let live: Bool
  let stale: Bool

  var body: some View {
    if let m = minutes {
      HStack(spacing: 2) {
        if !live { Image(systemName: "clock").font(.caption2) }
        Text(m == 0 ? "Arr" : "\(m) min").font(.subheadline.weight(live && !stale ? .semibold : .regular))
        if !live { Text("sched").font(.caption2) }
      }
      .foregroundStyle(stale ? Color.gray : (live ? Color.primary : Color.secondary))
      .accessibilityLabel(accessibility(m))
    } else {
      Text("–").foregroundStyle(.secondary).accessibilityLabel("No bus")
    }
  }

  private func accessibility(_ m: Int) -> String {
    var parts = [m == 0 ? "arriving" : "\(m) minutes"]
    if !live { parts.append("scheduled") }
    if stale { parts.append("old data") }
    return parts.joined(separator: ", ")
  }
}

struct FooterView: View {
  let entry: BusEntry
  let snapshot: WidgetSnapshot

  private var asOf: String {
    let f = DateFormatter()
    f.dateFormat = "HH:mm"
    return "as of \(f.string(from: snapshot.fetchedDate))"
  }

  var body: some View {
    HStack {
      Text(entry.isStale ? "Tap ↻ for live times" : asOf)
        .font(.caption2)
        .foregroundStyle(entry.isStale ? Color.orange : Color.secondary)
        .lineLimit(1)
      Spacer(minLength: 4)
      RefreshButton()
    }
  }
}

struct RefreshButton: View {
  var body: some View {
    if #available(iOS 17.0, *) {
      Button(intent: RefreshIntent()) {
        Image(systemName: "arrow.clockwise")
      }
      .buttonStyle(.plain)
      .font(.caption)
      .accessibilityLabel("Refresh")
    } else {
      Link(destination: Links.app) {
        Image(systemName: "arrow.clockwise").font(.caption)
      }
      .accessibilityLabel("Open the app to refresh")
    }
  }
}

struct EmptyStateView: View {
  var body: some View {
    VStack(spacing: 4) {
      Image(systemName: "bus").font(.title3)
      Text("Save a bus in the app").font(.caption).multilineTextAlignment(.center)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .widgetURL(Links.app)
  }
}

// MARK: - Lock Screen

struct RectangularView: View {
  let entry: BusEntry

  var body: some View {
    if let snap = entry.snapshot, let row = snap.rows.first {
      VStack(alignment: .leading, spacing: 1) {
        Text("\(row.serviceNo) · \(row.title)").font(.headline).lineLimit(1)
        if entry.isStale {
          Text("Tap ↻ for live times").font(.caption)
        } else {
          HStack(spacing: 8) {
            TimeText(minutes: snap.minutes(of: row, index: 0, at: entry.date),
                     live: row.live.first ?? false, stale: false)
            TimeText(minutes: snap.minutes(of: row, index: 1, at: entry.date),
                     live: row.live.count > 1 ? row.live[1] : false, stale: false)
          }
        }
      }
      .widgetURL(Links.stop(row.busStopCode))
    } else {
      Text("Save a bus in the app").font(.caption).widgetURL(Links.app)
    }
  }
}

struct InlineView: View {
  let entry: BusEntry

  var body: some View {
    if let snap = entry.snapshot, let row = snap.rows.first {
      if entry.isStale {
        Text("\(row.serviceNo): tap for live times")
      } else if let m = snap.minutes(of: row, index: 0, at: entry.date) {
        let live = row.live.first ?? false
        Text("\(row.serviceNo): \(m == 0 ? "Arr" : "\(m) min")\(live ? "" : " sched")")
      } else {
        Text("\(row.serviceNo): no bus")
      }
    } else {
      Text("Save a bus in the app")
    }
  }
}

// MARK: - iOS 16 / 17 background

extension View {
  @ViewBuilder func widgetBackground() -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { Color(.systemBackground) }
    } else {
      padding().background(Color(.systemBackground))
    }
  }
}
