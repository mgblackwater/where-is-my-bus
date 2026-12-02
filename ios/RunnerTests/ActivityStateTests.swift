import XCTest

/// The Live Activity's text for each state (ios/Shared/BusActivityAttributes.swift).
final class ActivityStateTests: XCTestCase {
  private let fetched = Date(timeIntervalSince1970: 1_764_807_120)

  private func model(_ values: [String: Any]) -> BusActivityModel {
    BusActivityModel.from { values[$0] }
  }

  private var base: [String: Any] {
    [
      "serviceNo": "961", "title": "Bt Batok Int", "busStopCode": "44229",
      "hasBus": true, "etaMs": NSNumber(value: Int64((fetched.timeIntervalSince1970 + 600) * 1000)),
      "live": true, "estimateFrom": "08:12",
    ]
  }

  func testLiveTimeShowsLiveMarkAndEstimateTime() {
    let m = model(base)
    XCTAssertEqual(m.mark, "live")
    XCTAssertEqual(m.detail(isStale: false), "live · estimate from 08:12")
    XCTAssertEqual(m.countdown(now: fetched)?.upperBound, fetched.addingTimeInterval(600))
    XCTAssertEqual(m.deepLink?.absoluteString, "whereismybus://stop/44229")
  }

  func testScheduledTimeIsLabelled() {
    var v = base
    v["live"] = false
    XCTAssertEqual(model(v).detail(isStale: false), "sched · estimate from 08:12")
  }

  func testStaleSaysTapForLiveTime() {
    XCTAssertEqual(model(base).detail(isStale: true), "Tap for live time")
  }

  func testNoBus() {
    var v = base
    v["hasBus"] = false
    let m = model(v)
    XCTAssertNil(m.eta)
    XCTAssertNil(m.countdown(now: fetched))
    XCTAssertEqual(m.fallback(now: fetched), "–")
    XCTAssertEqual(m.detail(isStale: false), "No bus right now · estimate from 08:12")
  }

  func testDueAfterTheEta() {
    let m = model(base)
    let later = fetched.addingTimeInterval(700)
    XCTAssertNil(m.countdown(now: later))
    XCTAssertEqual(m.fallback(now: later), "Due")
  }

  func testGetOffAlertShowsStopsLeft() {
    let m = model([
      "serviceNo": "961", "title": "Get off at Bt Batok Ctrl", "busStopCode": "43009",
      "hasBus": false, "etaMs": 0, "live": true, "estimateFrom": "",
      "alightText": "3 stops to Bt Batok Ctrl", "stopsLeft": NSNumber(value: 3),
    ])
    XCTAssertTrue(m.isAlight)
    XCTAssertEqual(m.detail(isStale: false), "3 stops to Bt Batok Ctrl")
    XCTAssertEqual(m.detail(isStale: true), "Lost location: watch for your stop")
    XCTAssertEqual(m.fallback(now: fetched), "3")
    XCTAssertNil(m.countdown(now: fetched))
  }

  func testValuesAsUserDefaultsStoresThem() {
    // UserDefaults hands back NSNumber for bools and ints.
    var v = base
    v["hasBus"] = NSNumber(value: true)
    v["live"] = NSNumber(value: false)
    let m = model(v)
    XCTAssertNotNil(m.eta)
    XCTAssertFalse(m.live)
  }
}
