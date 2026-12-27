import XCTest
@testable import Coast

final class TideCurveTests: XCTestCase {
    private let events: [TideEvent] = [
        TideEvent(time: Date(timeIntervalSince1970: 0), kind: .low, height: 1.0),
        TideEvent(time: Date(timeIntervalSince1970: 21600), kind: .high, height: 2.0),
        TideEvent(time: Date(timeIntervalSince1970: 43200), kind: .low, height: 1.2),
        TideEvent(time: Date(timeIntervalSince1970: 64800), kind: .high, height: 1.8),
        TideEvent(time: Date(timeIntervalSince1970: 86400), kind: .low, height: 1.1)
    ]

    func testCurveMatchesPublishedHighsAndLows() {
        let curve = TideCurveBuilder.curve(events: events, now: Date(timeIntervalSince1970: 21600))
        XCTAssertEqual(curve?.now, 0.25)
        XCTAssertEqual(curve?.points.first, TideCurve.Point(x: 0.0, height: 1.0))
        let atHigh = curve?.points.first { $0.x == 0.25 }
        XCTAssertEqual(atHigh?.height, 2.0)
        XCTAssertEqual(curve?.low, 1.0)
        XCTAssertEqual(curve?.high, 2.0)
        XCTAssertEqual(curve?.events.map(\.kind), [.low, .high, .low, .high, .low])
    }

    func testCosineMidpointIsHalfway() {
        let mid = TideCurveBuilder.height(at: Date(timeIntervalSince1970: 10800), events: events)
        XCTAssertEqual(mid!, 1.5, accuracy: 0.001)
    }

    func testCurveStartsAfterFirstCoveredSpan() {
        let curve = TideCurveBuilder.curve(events: events, now: Date(timeIntervalSince1970: 10800))
        XCTAssertEqual(curve?.points.first?.x, 0.125)
        XCTAssertNil(TideCurveBuilder.curve(events: Array(events.prefix(1)), now: Date(timeIntervalSince1970: 0)))
    }

    func testCountdownFormatting() {
        XCTAssertEqual(CoastMath.countdown(seconds: 6 * 3600 + 20 * 60), "in 6h 20m")
        XCTAssertEqual(CoastMath.countdown(seconds: 45 * 60), "in 45m")
        XCTAssertEqual(CoastMath.countdown(seconds: 2 * 3600), "in 2h")
        XCTAssertEqual(CoastMath.countdown(seconds: 0), "in 0m")
    }

    func testAdmiraltyParsingAndNearestStation() throws {
        let stationsJSON = """
        {"type":"FeatureCollection","features":[
          {"type":"Feature","geometry":{"type":"Point","coordinates":[-1.866666, 50.716666]},
           "properties":{"Id":"0037","Name":"Bournemouth"}},
          {"type":"Feature","geometry":{"type":"Point","coordinates":[-1.95, 50.68]},
           "properties":{"Id":"0036","Name":"Poole (Entrance)"}},
          {"type":"Feature","geometry":null,"properties":{"Id":"bad"}}
        ]}
        """.data(using: .utf8)!
        let stations = try AdmiraltyAPI.parseStations(stationsJSON)
        XCTAssertEqual(stations.count, 2)
        let nearest = AdmiraltyAPI.nearestStation(stations, latitude: 50.716, longitude: -1.88)
        XCTAssertEqual(nearest?.id, "0037")
        XCTAssertEqual(nearest?.name, "Bournemouth")
        XCTAssertEqual(nearest?.distance, 0.9)
        XCTAssertNil(AdmiraltyAPI.nearestStation(stations, latitude: -33.87, longitude: 151.21))

        let eventsJSON = """
        [
          {"EventType":"LowWater","DateTime":"2026-10-17T19:27:00","Height":1.2535},
          {"EventType":"HighWater","DateTime":"2026-12-17T12:00:00","Height":1.8},
          {"EventType":"Unknown","DateTime":"2026-10-17T20:00:00","Height":1.0}
        ]
        """.data(using: .utf8)!
        let parsed = try AdmiraltyAPI.parseEvents(eventsJSON)
        XCTAssertEqual(parsed.map(\.kind), [.low, .high])
        XCTAssertEqual(parsed[0].height, 1.25)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/London")!
        XCTAssertEqual(calendar.component(.hour, from: parsed[0].time), 20)
        XCTAssertEqual(calendar.component(.minute, from: parsed[0].time), 27)
    }
}
