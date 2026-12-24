import XCTest
@testable import Coast

final class SolarCalculatorTests: XCTestCase {
    private let bournemouth = CoastLocation.bournemouth
    private let london = TimeZone(identifier: "Europe/London")!

    func testNoonSunIsHighAndSouthOfBournemouth() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = london
        let noon = calendar.date(from: DateComponents(year: 2026, month: 6, day: 21, hour: 13, minute: 5))!
        let position = SolarCalculator.position(at: noon, latitude: bournemouth.latitude, longitude: bournemouth.longitude)
        XCTAssertGreaterThan(position.elevation, 55)
        XCTAssertEqual(position.azimuth, 180, accuracy: 20)
    }

    func testSunriseAzimuthIsEastishAndSunsetWestish() {
        let day = SolarCalculator.day(containing: date(2026, 6, 21), latitude: bournemouth.latitude, longitude: bournemouth.longitude, timeZone: london)
        XCTAssertNotNil(day.sunrise)
        XCTAssertNotNil(day.sunset)
        let rise = SolarCalculator.position(at: day.sunrise!, latitude: bournemouth.latitude, longitude: bournemouth.longitude)
        let set = SolarCalculator.position(at: day.sunset!, latitude: bournemouth.latitude, longitude: bournemouth.longitude)
        XCTAssertEqual(rise.elevation, -0.833, accuracy: 0.4)
        XCTAssertEqual(set.elevation, -0.833, accuracy: 0.4)
        XCTAssertLessThan(rise.azimuth, 90)
        XCTAssertGreaterThan(set.azimuth, 270)
    }

    func testGoldenAndBlueHourWindowsSitAroundSunset() {
        let day = SolarCalculator.day(containing: date(2026, 12, 21), latitude: bournemouth.latitude, longitude: bournemouth.longitude, timeZone: london)
        XCTAssertNotNil(day.eveningGolden)
        XCTAssertNotNil(day.eveningBlue)
        XCTAssertNotNil(day.sunset)
        XCTAssertLessThan(day.eveningGolden!.start, day.sunset!)
        XCTAssertGreaterThan(day.eveningGolden!.end, day.sunset!)
        XCTAssertEqual(day.eveningBlue!.start.timeIntervalSince(day.eveningGolden!.end), 0, accuracy: 90)
        let goldenStart = SolarCalculator.position(at: day.eveningGolden!.start, latitude: bournemouth.latitude, longitude: bournemouth.longitude)
        XCTAssertEqual(goldenStart.elevation, 6, accuracy: 0.5)
    }

    func testWinterDayIsShorterThanSummerDay() {
        let summer = SolarCalculator.day(containing: date(2026, 6, 21), latitude: bournemouth.latitude, longitude: bournemouth.longitude, timeZone: london)
        let winter = SolarCalculator.day(containing: date(2026, 12, 21), latitude: bournemouth.latitude, longitude: bournemouth.longitude, timeZone: london)
        let summerLength = summer.sunset!.timeIntervalSince(summer.sunrise!)
        let winterLength = winter.sunset!.timeIntervalSince(winter.sunrise!)
        XCTAssertGreaterThan(summerLength, winterLength + 6 * 3600)
    }

    func testNextGoldenHourCountdownIsInTheFuture() {
        let morning = date(2026, 12, 24, hour: 8)
        let next = SolarCalculator.nextGoldenHour(after: morning, latitude: bournemouth.latitude, longitude: bournemouth.longitude, timeZone: london)
        XCTAssertNotNil(next)
        XCTAssertGreaterThan(next!.end, morning)
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = london
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}
