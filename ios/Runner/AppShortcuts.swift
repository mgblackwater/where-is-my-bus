import AppIntents

/// Siri phrases and Shortcuts/Spotlight entries (spec F4).
struct BusShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: NextBusIntent(),
      phrases: [
        "When's my bus in \(.applicationName)",
        "When is my bus in \(.applicationName)",
        "Next \(\.$favourite) in \(.applicationName)",
        "When's the \(\.$favourite) in \(.applicationName)",
      ],
      shortTitle: "Next bus",
      systemImageName: "bus.fill"
    )
    AppShortcut(
      intent: StartAlertIntent(),
      phrases: [
        "Start a bus alert in \(.applicationName)",
        "Remind me about \(\.$favourite) in \(.applicationName)",
      ],
      shortTitle: "Bus alert",
      systemImageName: "bell.fill"
    )
  }

  static var shortcutTileColor: ShortcutTileColor = .blue
}
