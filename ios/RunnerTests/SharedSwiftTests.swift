import XCTest

/// Checks ios/Shared against the same fixtures the Dart tests read
/// (test/fixtures/), so the widget and the app agree.
final class SharedSwiftTests: XCTestCase {
  private func fixture(_ name: String) throws -> Data {
    let bundle = Bundle(for: SharedSwiftTests.self)
    let url = try XCTUnwrap(bundle.url(forResource: name, withExtension: "json"))
    return try Data(contentsOf: url)
  }

  func testSnapshotFixtureParses() throws {
    let json = String(data: try fixture("widget_snapshot"), encoding: .utf8)
    let snap = try XCTUnwrap(SnapshotParser.snapshot(from: json))
    XCTAssertEqual(snap.rows.count, 2)
    XCTAssertEqual(snap.rows[0].serviceNo, "961M")
    XCTAssertEqual(snap.rows[0].minutes, [3, nil])
    XCTAssertEqual(snap.rows[0].live, [true, false])
    XCTAssertEqual(snap.fetchedAt, 1_764_807_120_000)
    // Encoding and decoding again keeps it the same.
    XCTAssertEqual(SnapshotParser.snapshot(from: SnapshotParser.encode(snap)), snap)
  }

  func testSwiftParserMatchesDartRule() throws {
    let cases = try XCTUnwrap(
      JSONSerialization.jsonObject(with: try fixture("arrival_rule_cases")) as? [[String: Any]])
    XCTAssertFalse(cases.isEmpty)
    for c in cases {
      XCTAssertEqual(
        ArrivalRule.isLive(monitored: c["Monitored"], latitude: c["Latitude"], longitude: c["Longitude"]),
        c["live"] as? Bool,
        c["note"] as? String ?? "")
    }
  }

  func testStaleAfterFiveMinutes() {
    let fetched = Date(timeIntervalSince1970: 1_764_807_120)
    let snap = WidgetSnapshot(fetchedAt: Int64(fetched.timeIntervalSince1970 * 1000), rows: [])
    XCTAssertFalse(snap.isStale(at: fetched.addingTimeInterval(300)))
    XCTAssertTrue(snap.isStale(at: fetched.addingTimeInterval(301)))
  }

  func testCountdownFromFetchTime() {
    let fetched = Date(timeIntervalSince1970: 1_764_807_120)
    let row = WidgetRow(busStopCode: "1", serviceNo: "2", title: "t", minutes: [3, nil], live: [true, false])
    let snap = WidgetSnapshot(fetchedAt: Int64(fetched.timeIntervalSince1970 * 1000), rows: [row])
    XCTAssertEqual(snap.minutes(of: row, index: 0, at: fetched.addingTimeInterval(120)), 1)
    XCTAssertEqual(snap.minutes(of: row, index: 0, at: fetched.addingTimeInterval(600)), 0)
    XCTAssertNil(snap.minutes(of: row, index: 1, at: fetched))
  }

  func testLtaParseUsesTheRule() throws {
    let body = """
    {"Services":[{"ServiceNo":"961","NextBus":{"EstimatedArrival":"2026-12-04T08:03:00+08:00","Monitored":1,"Latitude":"1.31","Longitude":"103.8"},
    "NextBus2":{"EstimatedArrival":"2026-12-04T08:12:00+08:00","Monitored":0,"Latitude":"0","Longitude":"0"},
    "NextBus3":{"EstimatedArrival":"","Monitored":0,"Latitude":"","Longitude":""}}]}
    """
    let buses = LtaClient.parse(Data(body.utf8), service: "961")
    XCTAssertEqual(buses.count, 2)
    XCTAssertTrue(buses[0].live)
    XCTAssertFalse(buses[1].live)
    let now = buses[0].estimatedArrival.addingTimeInterval(-150)
    XCTAssertEqual(LtaClient.minutes(until: buses[0].estimatedArrival, from: now), 2)
  }
}
