import AppIntents
import UIKit

/// "Start a bus alert": opens the app at the reminder sheet for the bus.
/// A Live Activity can only start with the app in front.
struct StartAlertIntent: AppIntent {
  static var title: LocalizedStringResource = "Start a bus alert"
  static var description = IntentDescription("Opens the app to set an arrival reminder for your saved bus.")
  static var openAppWhenRun = true

  @Parameter(title: "Bus")
  var favourite: BusFavouriteEntity?

  @MainActor
  func perform() async throws -> some IntentResult {
    if let fav = favourite?.favourite ?? SnapshotParser.loadFavourites().first {
      await UIApplication.shared.open(BusFavouriteEntity.alertURL(for: fav))
    }
    return .result()
  }
}
