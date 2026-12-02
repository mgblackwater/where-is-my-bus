import AppIntents
import SwiftUI
import WidgetKit

/// Control Center (and Lock Screen / Action button) control: "Next bus"
/// opens the chosen saved bus's stop. iOS 18+.
@available(iOS 18.0, *)
struct NextBusControl: ControlWidget {
  static let kind = "NextBusControl"

  var body: some ControlWidgetConfiguration {
    AppIntentControlConfiguration(kind: Self.kind, intent: SelectBusControlIntent.self) { config in
      let fav = config.favourite?.favourite ?? BusFavouriteEntity.defaultFavourite()
      ControlWidgetButton(action: OpenBusStopIntent(stopCode: fav?.busStopCode)) {
        Label(fav.map { "Next \($0.serviceNo)" } ?? "Next bus", systemImage: "bus.fill")
      }
    }
    .displayName("Next bus")
    .description("Opens your saved bus in Where Is My Bus.")
  }
}

@available(iOS 18.0, *)
struct SelectBusControlIntent: ControlConfigurationIntent {
  static var title: LocalizedStringResource = "Choose a saved bus"

  @Parameter(title: "Bus")
  var favourite: BusFavouriteEntity?
}

/// Opens the app at a stop (Stop Detail), or at Home with no bus saved.
@available(iOS 18.0, *)
struct OpenBusStopIntent: AppIntent {
  static var title: LocalizedStringResource = "Open bus stop"
  static var openAppWhenRun = true
  static var isDiscoverable = false

  @Parameter(title: "Stop code")
  var stopCode: String?

  init() {}
  init(stopCode: String?) { self.stopCode = stopCode }

  func perform() async throws -> some IntentResult & OpensIntent {
    let url = stopCode.map { URL(string: "whereismybus://stop/\($0)?homeWidget")! }
      ?? URL(string: "whereismybus://home?homeWidget")!
    return .result(opensIntent: OpenURLIntent(url))
  }
}
