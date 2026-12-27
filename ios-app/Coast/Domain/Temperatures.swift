import Foundation

enum Temperatures {
    static func valid(_ value: Double?, low: Double, high: Double) -> Bool {
        guard let value, value.isFinite else { return false }
        return value >= low && value <= high
    }

    /// NWS exposed-skin index; only defined at ≤10°C and >3 mph.
    static func windChill(air: Double?, windMph: Double?) -> Double? {
        guard valid(air, low: -90, high: 60), valid(windMph, low: 0, high: 250),
              let air, let windMph, air <= 10, windMph > 3 else { return nil }
        let fahrenheit = air * 1.8 + 32
        let chill = 35.74 + 0.6215 * fahrenheit - 35.75 * pow(windMph, 0.16) + 0.4275 * fahrenheit * pow(windMph, 0.16)
        return ((chill - 32) / 1.8 * 10).rounded() / 10
    }

    static func readings(sea: Double?, air: Double?, feels: Double?, windMph: Double?) -> TemperatureReadings {
        let air = valid(air, low: -90, high: 60) ? air : nil
        return TemperatureReadings(
            sea: valid(sea, low: -3, high: 45) ? sea : nil,
            air: air,
            feels: valid(feels, low: -110, high: 80) ? feels : nil,
            windChill: windChill(air: air, windMph: valid(windMph, low: 0, high: 250) ? windMph : nil)
        )
    }
}
