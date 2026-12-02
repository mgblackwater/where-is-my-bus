import AppIntents
import SwiftUI

/// "When's my bus in Where Is My Bus?" / "Next 961 in Where Is My Bus".
/// Answers out loud and on screen without opening the app.
struct NextBusIntent: AppIntent {
  static var title: LocalizedStringResource = "Next bus"
  static var description = IntentDescription("Says when your saved bus is coming.")
  static var openAppWhenRun = false

  @Parameter(title: "Bus")
  var favourite: BusFavouriteEntity?

  static var parameterSummary: some ParameterSummary {
    Summary("Next \(\.$favourite)")
  }

  func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetView {
    guard let fav = favourite?.favourite ?? SnapshotParser.loadFavourites().first else {
      return .result(dialog: IntentDialog(stringLiteral: NextBusAnswer.noFavourites),
                     view: NextBusSnippet(text: NextBusAnswer.noFavourites))
    }
    let text: String
    if let client = LtaClient.fromSharedStore() {
      text = await NextBusAnswer.answer(for: fav) { stop, service in
        try await client.arrivals(stop: stop, service: service)
      }
    } else {
      text = NextBusAnswer.failed
    }
    return .result(dialog: IntentDialog(stringLiteral: text), view: NextBusSnippet(text: text))
  }
}

struct NextBusSnippet: View {
  let text: String

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: "bus.fill").font(.title2).foregroundStyle(.blue)
      Text(text).font(.body)
    }
    .padding()
  }
}
