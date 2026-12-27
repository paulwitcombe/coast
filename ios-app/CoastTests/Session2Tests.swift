import XCTest
@testable import Coast

final class Session2Tests: XCTestCase {
    func testStormPhaseDetectsThunderstorm() {
        let phase = StormOutlook.phase(
            weatherCode: 95,
            precipitationMm: 3,
            gustMph: 30,
            cape: 800,
            pressureTrend: .falling,
            cloudLow: 90,
            cloudMid: 80,
            previousPrecip: 0
        )
        XCTAssertEqual(phase, .storm)
    }

    func testStormPhaseDetectsClearingAfterRain() {
        let phase = StormOutlook.phase(
            weatherCode: 2,
            precipitationMm: 0.1,
            gustMph: 12,
            cape: 40,
            pressureTrend: .rising,
            cloudLow: 30,
            cloudMid: 40,
            previousPrecip: 2.0
        )
        XCTAssertEqual(phase, .clearing)
    }

    func testStormPhaseDetectsBuildingPressureFall() {
        let phase = StormOutlook.phase(
            weatherCode: 3,
            precipitationMm: 0,
            gustMph: 24,
            cape: 200,
            pressureTrend: .falling,
            cloudLow: 80,
            cloudMid: 75,
            previousPrecip: 0
        )
        XCTAssertEqual(phase, .building)
    }

    func testPressureTrendUsesThreeHourChange() {
        let now = Date(timeIntervalSince1970: 10_000)
        let hourly = [
            HourlyWeather(time: now.addingTimeInterval(-3 * 3600), temperatureC: 8, windMph: 10, cloudCover: 40, weatherCode: 2, pressureHPa: 1018, gustMph: 12, precipitationMm: 0, cape: 10, cloudLow: 20, cloudMid: 20, cloudHigh: 20),
            HourlyWeather(time: now, temperatureC: 8, windMph: 10, cloudCover: 40, weatherCode: 2, pressureHPa: 1015, gustMph: 12, precipitationMm: 0, cape: 10, cloudLow: 20, cloudMid: 20, cloudHigh: 20)
        ]
        let trend = StormOutlook.pressureTrend(hourly: hourly, at: now)
        XCTAssertEqual(trend.trend, .falling)
        XCTAssertEqual(trend.change!, -3, accuracy: 0.01)
    }

    func testInlandSpotSkipsTideRuleInsteadOfFailing() {
        var rules = ConditionsRule.defaults()
        for index in rules.indices {
            rules[index].enabled = rules[index].kind == .tideState || rules[index].kind == .goldenHour
        }
        let windows = ConditionsMatcher.windows(
            spots: [.salisburyPlain()],
            rules: rules,
            tides: [],
            hourly: SampleData.weather().hourly,
            now: Date(),
            days: 2,
            coastalSpotIDs: []
        )
        XCTAssertFalse(windows.isEmpty)
        XCTAssertTrue(windows.allSatisfy { !$0.checks.contains(where: { $0.kind == .tideState }) })
    }

    func testStormRuleCanLineUp() {
        let rule = ConditionsRule.defaults().first { $0.kind == .stormPhase }!
        var enabled = rule
        enabled.enabled = true
        enabled.stormPhase = .storm
        let storm = StormSnapshot(phase: .storm, pressureHPa: 996, pressureTrend: .falling, pressureChangeHPa: -4, gustMph: 38, precipitationMm: 3, cape: 700, weatherCode: 95, cloudLow: 90, cloudMid: 80, cloudHigh: 50, summary: "")
        let check = ConditionsMatcher.check(
            rule: enabled,
            spot: .bournemouthPier(),
            light: .goldenHour,
            interval: DateInterval(start: Date(), duration: 1800),
            tideState: .low,
            sun: SolarPosition(azimuth: 180, elevation: 2),
            weather: nil,
            storm: storm
        )
        XCTAssertTrue(check.linedUp)
    }

    func testWeekendPlannerFindsSaturdayAndSundayOnly() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/London")!
        let saturday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 26, hour: 15))!
        let friday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 15))!
        XCTAssertTrue(WeekendPlanner.isActive(now: friday, start: .friday, timeZone: calendar.timeZone))
        XCTAssertTrue(WeekendPlanner.isActive(now: friday, start: .wednesday, timeZone: calendar.timeZone))
        let thursday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 15))!
        XCTAssertFalse(WeekendPlanner.isActive(now: thursday, start: .friday, timeZone: calendar.timeZone))

        let window = PlanningWindow(
            id: "sat",
            spot: .bournemouthPier(),
            start: saturday,
            end: saturday.addingTimeInterval(3600),
            light: .goldenHour,
            checks: [ConditionCheck(kind: .goldenHour, linedUp: true, detail: "Golden hour")],
            tideHeight: 0.6,
            tideState: .low,
            sunAzimuth: 220,
            cloudCover: 40,
            windMph: 8,
            stormPhase: .quiet
        )
        let found = WeekendPlanner.weekendWindows([window], now: friday, timeZone: calendar.timeZone)
        XCTAssertEqual(found.map(\.id), ["sat"])
        XCTAssertEqual(WeekendPlanner.notificationID(for: window), "weekend-sat")
    }

    func testSiteClassifierTreatsEmptyMarineAsInland() {
        XCTAssertEqual(SiteClassifier.kind(marine: SampleData.inlandMarine(), tideStation: nil), .inland)
        XCTAssertEqual(SiteClassifier.kind(marine: SampleData.marine(), tideStation: nil), .coastal)
    }

    func testTermExplainersCoverPressureAndCape() {
        XCTAssertTrue(TermExplainer.pressure.body.contains("hectopascals"))
        XCTAssertTrue(TermExplainer.cape.title.contains("CAPE"))
    }
}
