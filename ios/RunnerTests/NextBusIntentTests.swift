import XCTest

/// What Siri says for "When's my bus?" (ios/Shared/NextBusAnswer.swift),
/// with a fake LTA fetch.
final class NextBusIntentTests: XCTestCase {
  private let now = Date(timeIntervalSince1970: 1_764_807_120)
  private let fav = WidgetFavourite(busStopCode: "44229", serviceNo: "961", title: "Bt Batok Int")

  private func answer(_ buses: [LtaClient.Bus]?, favourite: WidgetFavourite? = nil) async -> String {
    await NextBusAnswer.answer(
      for: favourite ?? fav,
      now: now,
      fetch: { _, _ in
        guard let buses else { throw URLError(.notConnectedToInternet) }
        return buses
      })
  }

  private func bus(_ seconds: TimeInterval, live: Bool) -> LtaClient.Bus {
    LtaClient.Bus(estimatedArrival: now.addingTimeInterval(seconds), live: live)
  }

  func testLiveTime() async {
    let text = await answer([bus(4 * 60 + 20, live: true), bus(12 * 60, live: false)])
    XCTAssertEqual(text, "961 at Bt Batok Int: 4 minutes, live. Then 12 minutes, scheduled.")
  }

  func testScheduledSaysScheduled() async {
    let text = await answer([bus(7 * 60 + 5, live: false)])
    XCTAssertEqual(text, "961 at Bt Batok Int: 7 minutes, scheduled.")
  }

  func testOneMinuteAndArriving() async {
    let one = await answer([bus(80, live: true)])
    XCTAssertEqual(one, "961 at Bt Batok Int: 1 minute, live.")
    let arr = await answer([bus(20, live: true)])
    XCTAssertEqual(arr, "961 at Bt Batok Int: arriving now, live.")
  }

  func testNoServiceSaysNoBusIsDue() async {
    let text = await answer([])
    XCTAssertEqual(text, "No 961 bus is due at Bt Batok Int right now.")
  }

  func testNetworkFailureSaysCouldNotGetLiveTimes() async {
    let text = await answer(nil)
    XCTAssertEqual(text, "Couldn't get live times. Open the app to try again.")
  }

  func testNoFavouritesYet() {
    XCTAssertEqual(NextBusAnswer.noFavourites, "Save a bus in Where Is My Bus first, then ask again.")
  }

  func testEntityIdRoundTrip() {
    let id = BusFavouriteEntity.id(for: fav)
    XCTAssertEqual(id, "44229_961")
    let parsed = BusFavouriteEntity.find(id, in: [fav])
    XCTAssertEqual(parsed?.title, "Bt Batok Int")
    XCTAssertNil(BusFavouriteEntity.find("nope", in: [fav]))
  }

  func testControlLinkOpensTheStop() {
    XCTAssertEqual(
      BusFavouriteEntity.stopURL(for: fav).absoluteString,
      "whereismybus://stop/44229?homeWidget")
    XCTAssertEqual(
      BusFavouriteEntity.alertURL(for: fav).absoluteString,
      "whereismybus://alert/44229/961?homeWidget")
  }
}
