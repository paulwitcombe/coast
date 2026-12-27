import XCTest
@testable import Coast

final class TemperatureTests: XCTestCase {
    func testReadingsArePlainValues() {
        let result = Temperatures.readings(sea: 17.1, air: 12.8, feels: 9.6, windMph: 8.3)
        XCTAssertEqual(result.sea, 17.1)
        XCTAssertEqual(result.air, 12.8)
        XCTAssertEqual(result.feels, 9.6)
        XCTAssertNil(result.windChill)
    }

    func testInvalidInputsBecomeNil() {
        XCTAssertNil(Temperatures.readings(sea: 100, air: 20, feels: 20, windMph: 5).sea)
        XCTAssertEqual(Temperatures.readings(sea: 0, air: 0, feels: 0, windMph: 0).sea, 0)
        XCTAssertNil(Temperatures.readings(sea: 10, air: nil, feels: nil, windMph: 20).windChill)
    }

    func testWindChillKnownValueAndDomain() {
        // NWS chart rounds to -19 F; allow its half-degree F rounding.
        let air = -32 / 1.8
        let expected = (-19 - 32) / 1.8
        XCTAssertEqual(Temperatures.windChill(air: air, windMph: 15)!, expected, accuracy: 0.3)
        XCTAssertNil(Temperatures.windChill(air: 10.1, windMph: 10))
        XCTAssertNil(Temperatures.windChill(air: 10, windMph: 3))
        XCTAssertNotNil(Temperatures.windChill(air: 10, windMph: 3.1))
        XCTAssertNil(Temperatures.windChill(air: nil, windMph: 10))
    }

    func testFahrenheitDisplay() {
        XCTAssertEqual(TemperatureUnit.fahrenheit.display(0), "32.0°F")
        XCTAssertEqual(TemperatureUnit.celsius.display(nil), "—")
    }
}
