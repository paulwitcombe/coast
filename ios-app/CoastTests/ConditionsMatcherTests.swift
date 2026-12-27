import XCTest
@testable import Coast

final class ConditionsMatcherTests: XCTestCase {
    func testWindowLinesUpWhenEveryEnabledRuleMatches() {
        let spot = SpotProfile.bournemouthPier()
        let start = Date(timeIntervalSince1970: 1_798_100_000)
        let interval = DateInterval(start: start, duration: 3600)
        let mid = start.addingTimeInterval(1800)
        let tides = [
            TideEvent(time: start.addingTimeInterval(-1800), kind: .high, height: 2.1),
            TideEvent(time: mid, kind: .low, height: 0.6),
            TideEvent(time: start.addingTimeInterval(6 * 3600), kind: .high, height: 2.0)
        ]
        let hourly = [HourlyWeather(time: mid, temperatureC: 8, windMph: 10, cloudCover: 45, weatherCode: 2, pressureHPa: 1018, gustMph: 14, precipitationMm: 0, cape: 20, cloudLow: 20, cloudMid: 30, cloudHigh: 40)]
        let rules = ConditionsRule.defaults()
        let window = ConditionsMatcher.evaluate(
            spot: spot,
            rules: rules,
            light: .goldenHour,
            interval: interval,
            at: mid,
            tides: tides,
            hourly: hourly
        )
        XCTAssertEqual(window.tideState, .low)
        XCTAssertTrue(window.checks.contains { $0.kind == .tideState && $0.linedUp })
        XCTAssertTrue(window.checks.contains { $0.kind == .goldenHour && $0.linedUp })
        XCTAssertTrue(window.checks.contains { $0.kind == .cloudCover && $0.linedUp })
        XCTAssertTrue(window.checks.contains { $0.kind == .wind && $0.linedUp })
    }

    func testFacingRuleFailsWhenSunIsOppositeTheSpot() {
        var spot = SpotProfile.bournemouthPier()
        spot.facingDegrees = 0
        let rule = ConditionsRule.defaults().first { $0.kind == .facingAlignment }!
        let sun = SolarPosition(azimuth: 180, elevation: 2)
        let check = ConditionsMatcher.check(
            rule: rule,
            spot: spot,
            light: .goldenHour,
            interval: DateInterval(start: Date(), duration: 1800),
            tideState: .low,
            sun: sun,
            weather: nil
        )
        XCTAssertFalse(check.linedUp)
    }

    func testFacingRulePassesWhenSunMatchesSpotBearing() {
        let spot = SpotProfile.bournemouthPier()
        let rule = ConditionsRule.defaults().first { $0.kind == .facingAlignment }!
        let sun = SolarPosition(azimuth: 188, elevation: 1)
        let check = ConditionsMatcher.check(
            rule: rule,
            spot: spot,
            light: .goldenHour,
            interval: DateInterval(start: Date(), duration: 1800),
            tideState: .low,
            sun: sun,
            weather: nil
        )
        XCTAssertTrue(check.linedUp)
    }

    func testDisabledRulesAreIgnoredAndNoScoreIsProduced() {
        var rules = ConditionsRule.defaults()
        for index in rules.indices { rules[index].enabled = rules[index].kind == .goldenHour }
        let windows = ConditionsMatcher.windows(
            spots: [.bournemouthPier()],
            rules: rules,
            tides: PreviewTideProvider.sampleEvents(around: Date(), location: .bournemouth),
            hourly: SampleData.weather().hourly,
            now: Date(),
            days: 2
        )
        XCTAssertFalse(windows.isEmpty)
        XCTAssertTrue(windows.allSatisfy { $0.checks.count == 1 && $0.checks[0].kind == .goldenHour })
        XCTAssertTrue(windows.filter { $0.light == .goldenHour }.allSatisfy(\.linedUp))
    }

    func testAngularDifferenceWrapsAroundNorth() {
        XCTAssertEqual(CoastMath.angularDifference(10, 350), 20, accuracy: 0.001)
        XCTAssertEqual(CoastMath.bearing(0), "N")
        XCTAssertEqual(CoastMath.bearing(90), "E")
        XCTAssertEqual(CoastMath.knots(1.852, unit: "km/h"), 1.0)
    }
}
