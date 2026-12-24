import Foundation

enum CoastMath {
    static let bearings = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]

    static func bearing(_ value: Double?) -> String {
        guard let value, value.isFinite else { return "—" }
        let wrapped = (value.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        return bearings[Int((wrapped + 11.25) / 22.5) % 16]
    }

    static func knots(_ value: Double?, unit: String?) -> Double? {
        guard let value, value.isFinite, let unit else { return nil }
        let factors = ["km/h": 1 / 1.852, "m/s": 1.943844, "kn": 1.0, "knots": 1.0, "mph": 0.868976]
        guard let factor = factors[unit] else { return nil }
        return (value * factor * 100).rounded() / 100
    }

    static func distanceKm(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let r = Double.pi / 180
        let a = pow(sin((lat2 - lat1) * r / 2), 2) + cos(lat1 * r) * cos(lat2 * r) * pow(sin((lon2 - lon1) * r / 2), 2)
        return 6371 * 2 * asin(sqrt(min(1, max(0, a))))
    }

    static func angularDifference(_ a: Double, _ b: Double) -> Double {
        let delta = abs((a - b).truncatingRemainder(dividingBy: 360))
        return min(delta, 360 - delta)
    }

    static func countdown(seconds: TimeInterval) -> String {
        let minutes = max(0, Int((seconds / 60).rounded()))
        let hours = minutes / 60
        let rest = minutes % 60
        var parts: [String] = []
        if hours > 0 { parts.append("\(hours)h") }
        if rest > 0 || hours == 0 { parts.append("\(rest)m") }
        return "in " + parts.joined(separator: " ")
    }

    static func weatherSummary(_ code: Int?) -> String {
        guard let code else { return "Unavailable" }
        switch code {
        case 0: return "Clear"
        case 1: return "Mainly clear"
        case 2: return "Partly cloudy"
        case 3: return "Overcast"
        case 45, 48: return "Fog"
        case 51, 53, 55, 56, 57: return "Drizzle"
        case 61, 63, 65, 66, 67, 80, 81, 82: return "Rain / showers"
        case 71, 73, 75, 77, 85, 86: return "Snow"
        case 95, 96, 99: return "Thunderstorms"
        default: return "Unavailable"
        }
    }

    static func countryAbbreviation(_ code: String?) -> String {
        let code = (code ?? "").trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return code == "GB" ? "UK" : code
    }
}
