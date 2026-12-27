import Foundation

enum TemperatureUnit: String, Codable, CaseIterable, Identifiable {
    case celsius = "C"
    case fahrenheit = "F"

    var id: String { rawValue }
    var symbol: String { self == .celsius ? "°C" : "°F" }

    func display(_ celsius: Double?) -> String {
        guard let celsius else { return "—" }
        let value = self == .celsius ? celsius : celsius * 1.8 + 32
        return String(format: "%.1f%@", value, symbol)
    }
}

struct CoastLocation: Codable, Equatable, Hashable, Identifiable {
    var name: String
    var detail: String
    var country: String
    var latitude: Double
    var longitude: Double
    var marineLatitude: Double
    var marineLongitude: Double
    var timezone: String

    var id: String { "\(name)|\(latitude)|\(longitude)" }

    var label: String {
        let country = country.isEmpty ? "" : ",\(country)"
        return "\(name)\(country) · \(detail)"
    }

    var timeZone: TimeZone { TimeZone(identifier: timezone) ?? .gmt }

    static let bournemouth = CoastLocation(
        name: "Bournemouth",
        detail: "BH2 5HA · Pier & bay",
        country: "UK",
        latitude: 50.716,
        longitude: -1.88,
        marineLatitude: 50.70,
        marineLongitude: -1.88,
        timezone: "Europe/London"
    )

    static let salisbury = CoastLocation(
        name: "Salisbury",
        detail: "Inland · cathedral & plain",
        country: "UK",
        latitude: 51.069,
        longitude: -1.794,
        marineLatitude: 51.069,
        marineLongitude: -1.794,
        timezone: "Europe/London"
    )
}

enum TideKind: String, Codable, Equatable {
    case high
    case low

    var title: String { self == .high ? "High" : "Low" }
    var waterTitle: String { self == .high ? "High water" : "Low water" }
    var arrow: String { self == .high ? "↑" : "↓" }
}

struct TideEvent: Equatable, Hashable {
    var time: Date
    var kind: TideKind
    var height: Double
}

struct TideStation: Equatable {
    var id: String
    var name: String
    var latitude: Double
    var longitude: Double
    var distance: Double
}

enum TideState: String, Codable, CaseIterable, Identifiable {
    case low, mid, high, rising, falling

    var id: String { rawValue }

    var title: String {
        switch self {
        case .low: return "Low"
        case .mid: return "Mid"
        case .high: return "High"
        case .rising: return "Rising"
        case .falling: return "Falling"
        }
    }
}

enum LightWindowKind: String, Codable, CaseIterable, Identifiable {
    case goldenHour
    case blueHour
    case sunrise
    case sunset

    var id: String { rawValue }

    var title: String {
        switch self {
        case .goldenHour: return "Golden hour"
        case .blueHour: return "Blue hour"
        case .sunrise: return "Sunrise"
        case .sunset: return "Sunset"
        }
    }
}

struct SpotProfile: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var location: CoastLocation
    var facingDegrees: Double?
    var idealTide: TideState?
    var subject: String
    var notes: String

    static func bournemouthPier() -> SpotProfile {
        SpotProfile(
            id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEE0001")!,
            name: "Bournemouth Pier",
            location: .bournemouth,
            facingDegrees: 180,
            idealTide: .low,
            subject: "Pier & bay",
            notes: "Low tide opens the sand around the pier. Evening sun sits near south-west in winter."
        )
    }

    static func salisburyPlain() -> SpotProfile {
        SpotProfile(
            id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEE0002")!,
            name: "Salisbury Plain",
            location: .salisbury,
            facingDegrees: 250,
            idealTide: nil,
            subject: "Open downland",
            notes: "Inland landscape. Tide and marine readings do not apply."
        )
    }
}

enum RuleKind: String, Codable, CaseIterable, Identifiable {
    case tideState
    case goldenHour
    case blueHour
    case cloudCover
    case wind
    case facingAlignment
    case stormPhase

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tideState: return "Tide state"
        case .goldenHour: return "Golden hour"
        case .blueHour: return "Blue hour"
        case .cloudCover: return "Cloud cover"
        case .wind: return "Wind"
        case .facingAlignment: return "Sun facing"
        case .stormPhase: return "Storm phase"
        }
    }
}

struct ConditionsRule: Codable, Equatable, Identifiable {
    var id: UUID
    var kind: RuleKind
    var enabled: Bool
    var tideState: TideState?
    var maxWindMph: Double?
    var cloudMin: Double?
    var cloudMax: Double?
    var facingToleranceDegrees: Double?
    var stormPhase: StormPhase?

    static func defaults() -> [ConditionsRule] {
        [
            ConditionsRule(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEE0101")!, kind: .tideState, enabled: true, tideState: nil, maxWindMph: nil, cloudMin: nil, cloudMax: nil, facingToleranceDegrees: nil, stormPhase: nil),
            ConditionsRule(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEE0102")!, kind: .goldenHour, enabled: true, tideState: nil, maxWindMph: nil, cloudMin: nil, cloudMax: nil, facingToleranceDegrees: nil, stormPhase: nil),
            ConditionsRule(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEE0103")!, kind: .blueHour, enabled: false, tideState: nil, maxWindMph: nil, cloudMin: nil, cloudMax: nil, facingToleranceDegrees: nil, stormPhase: nil),
            ConditionsRule(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEE0104")!, kind: .cloudCover, enabled: true, tideState: nil, maxWindMph: nil, cloudMin: 20, cloudMax: 75, facingToleranceDegrees: nil, stormPhase: nil),
            ConditionsRule(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEE0105")!, kind: .wind, enabled: true, tideState: nil, maxWindMph: 18, cloudMin: nil, cloudMax: nil, facingToleranceDegrees: nil, stormPhase: nil),
            ConditionsRule(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEE0106")!, kind: .facingAlignment, enabled: true, tideState: nil, maxWindMph: nil, cloudMin: nil, cloudMax: nil, facingToleranceDegrees: 25, stormPhase: nil),
            ConditionsRule(id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEE0107")!, kind: .stormPhase, enabled: false, tideState: nil, maxWindMph: nil, cloudMin: nil, cloudMax: nil, facingToleranceDegrees: nil, stormPhase: .clearing)
        ]
    }

    static func merged(_ saved: [ConditionsRule]) -> [ConditionsRule] {
        var rules = saved
        for fallback in defaults() where !rules.contains(where: { $0.kind == fallback.kind }) {
            rules.append(fallback)
        }
        return rules
    }
}

struct WeatherNow: Equatable {
    var time: Date
    var temperatureC: Double?
    var feelsLikeC: Double?
    var windMph: Double?
    var windDirection: Double?
    var weatherCode: Int?
    var cloudCover: Double?
    var pressureHPa: Double?
    var gustMph: Double?
    var precipitationMm: Double?
    var cape: Double?
    var cloudLow: Double?
    var cloudMid: Double?
    var cloudHigh: Double?
}

struct MarineNow: Equatable {
    var time: Date
    var currentSpeedKn: Double?
    var currentDirection: Double?
    var waveHeightM: Double?
    var seaTemperatureC: Double?
    var gridLatitude: Double?
    var gridLongitude: Double?
    var gridDistanceKm: Double?
}

struct HourlyWeather: Equatable {
    var time: Date
    var temperatureC: Double?
    var windMph: Double?
    var cloudCover: Double?
    var weatherCode: Int?
    var pressureHPa: Double?
    var gustMph: Double?
    var precipitationMm: Double?
    var cape: Double?
    var cloudLow: Double?
    var cloudMid: Double?
    var cloudHigh: Double?
}

struct TemperatureReadings: Equatable {
    var sea: Double?
    var air: Double?
    var feels: Double?
    var windChill: Double?
}

struct TideCurve: Equatable {
    struct Point: Equatable {
        var x: Double
        var height: Double
    }

    struct Marker: Equatable {
        var x: Double
        var kind: TideKind
    }

    var points: [Point]
    var low: Double
    var high: Double
    var now: Double
    var events: [Marker]
}

struct SolarPosition: Equatable {
    var azimuth: Double
    var elevation: Double
}

struct SolarDay: Equatable {
    var sunrise: Date?
    var sunset: Date?
    var morningGolden: DateInterval?
    var eveningGolden: DateInterval?
    var morningBlue: DateInterval?
    var eveningBlue: DateInterval?
}

struct ConditionCheck: Equatable, Identifiable {
    var id: String { kind.rawValue }
    var kind: RuleKind
    var linedUp: Bool
    var detail: String
}

struct PlanningWindow: Equatable, Identifiable {
    var id: String
    var spot: SpotProfile
    var start: Date
    var end: Date
    var light: LightWindowKind
    var checks: [ConditionCheck]
    var tideHeight: Double?
    var tideState: TideState?
    var sunAzimuth: Double?
    var cloudCover: Double?
    var windMph: Double?
    var stormPhase: StormPhase?

    var linedUp: Bool { !checks.isEmpty && checks.allSatisfy(\.linedUp) }
    var linedUpCount: Int { checks.filter(\.linedUp).count }
}

enum TideAvailability: Equatable {
    case live
    case sample(reason: String)
    case unavailable(reason: String)
}
