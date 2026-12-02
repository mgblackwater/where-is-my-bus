import AppIntents
import Foundation

/// A saved bus, for Siri, Shortcuts and the Control Center control. The
/// list comes from the App Group (written by lib/services/widget_service.dart).
struct BusFavouriteEntity: AppEntity {
  static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Saved bus")
  static var defaultQuery = BusFavouriteQuery()

  let id: String
  let serviceNo: String
  let busStopCode: String
  let title: String

  var displayRepresentation: DisplayRepresentation {
    DisplayRepresentation(title: "\(serviceNo) at \(title)")
  }

  init(_ fav: WidgetFavourite) {
    id = Self.id(for: fav)
    serviceNo = fav.serviceNo
    busStopCode = fav.busStopCode
    title = fav.title
  }

  var favourite: WidgetFavourite {
    WidgetFavourite(busStopCode: busStopCode, serviceNo: serviceNo, title: title)
  }

  static func id(for fav: WidgetFavourite) -> String { "\(fav.busStopCode)_\(fav.serviceNo)" }

  static func find(_ id: String, in favs: [WidgetFavourite]) -> WidgetFavourite? {
    favs.first { Self.id(for: $0) == id }
  }

  static func stopURL(for fav: WidgetFavourite) -> URL {
    URL(string: "whereismybus://stop/\(fav.busStopCode)?homeWidget")!
  }

  static func alertURL(for fav: WidgetFavourite) -> URL {
    URL(string: "whereismybus://alert/\(fav.busStopCode)/\(fav.serviceNo)?homeWidget")!
  }

  /// The bus chosen in Settings for the Control Center control, else the
  /// first saved bus.
  static func defaultFavourite() -> WidgetFavourite? {
    let favs = SnapshotParser.loadFavourites()
    if let chosen = SharedStore.defaults?.string(forKey: SharedStore.controlFavouriteKey),
       let match = find(chosen, in: favs) {
      return match
    }
    return favs.first
  }
}

struct BusFavouriteQuery: EntityQuery {
  func entities(for identifiers: [String]) async throws -> [BusFavouriteEntity] {
    let favs = SnapshotParser.loadFavourites()
    return identifiers.compactMap { id in
      BusFavouriteEntity.find(id, in: favs).map(BusFavouriteEntity.init)
    }
  }

  func suggestedEntities() async throws -> [BusFavouriteEntity] {
    SnapshotParser.loadFavourites().map(BusFavouriteEntity.init)
  }

  func defaultResult() async -> BusFavouriteEntity? {
    BusFavouriteEntity.defaultFavourite().map(BusFavouriteEntity.init)
  }
}
