import AppIntents
import WidgetKit

/// Tap ↻ on iOS 17+: fetch from LTA inside the extension and redraw,
/// without opening the app.
@available(iOS 17.0, *)
struct RefreshIntent: AppIntent {
  static var title: LocalizedStringResource = "Refresh bus times"
  static var description = IntentDescription("Fetches the latest times for your saved buses.")

  func perform() async throws -> some IntentResult {
    _ = await Provider.refreshedSnapshot()
    WidgetCenter.shared.reloadTimelines(ofKind: BusWidget.kind)
    return .result()
  }
}
