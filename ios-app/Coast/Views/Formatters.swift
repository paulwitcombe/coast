import Foundation

enum CoastFormat {
    static func clock(_ date: Date?, zone: TimeZone) -> String {
        guard let date else { return "—" }
        let formatter = DateFormatter()
        formatter.timeZone = zone
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    static func dayClock(_ date: Date, zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = zone
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEE HH:mm"
        return formatter.string(from: date)
    }

    static func day(_ date: Date, zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = zone
        formatter.locale = Locale(identifier: "en_GB")
        formatter.dateFormat = "EEE d MMM"
        return formatter.string(from: date)
    }

    static func metres(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.1f m", value)
    }

    static func knots(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.1f kn", value)
    }
}
