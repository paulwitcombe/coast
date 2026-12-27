import Foundation

struct CoastPreferences: Codable, Equatable {
    var location: CoastLocation
    var temperatureUnit: TemperatureUnit
    var spots: [SpotProfile]
    var rules: [ConditionsRule]
    var previewMode: Bool
    var monochrome: Bool
    var useCurrentLocation: Bool
    var weekendMode: Bool
    var weekendStart: WeekendStartDay

    static let `default` = CoastPreferences(
        location: .bournemouth,
        temperatureUnit: .celsius,
        spots: [.bournemouthPier()],
        rules: ConditionsRule.defaults(),
        previewMode: false,
        monochrome: false,
        useCurrentLocation: false,
        weekendMode: false,
        weekendStart: .thursday
    )

    enum CodingKeys: String, CodingKey {
        case location, temperatureUnit, spots, rules, previewMode
        case monochrome, useCurrentLocation, weekendMode, weekendStart
    }

    init(location: CoastLocation, temperatureUnit: TemperatureUnit, spots: [SpotProfile], rules: [ConditionsRule], previewMode: Bool, monochrome: Bool, useCurrentLocation: Bool, weekendMode: Bool, weekendStart: WeekendStartDay) {
        self.location = location
        self.temperatureUnit = temperatureUnit
        self.spots = spots
        self.rules = rules
        self.previewMode = previewMode
        self.monochrome = monochrome
        self.useCurrentLocation = useCurrentLocation
        self.weekendMode = weekendMode
        self.weekendStart = weekendStart
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        location = try container.decode(CoastLocation.self, forKey: .location)
        temperatureUnit = try container.decode(TemperatureUnit.self, forKey: .temperatureUnit)
        spots = try container.decode([SpotProfile].self, forKey: .spots)
        rules = ConditionsRule.merged(try container.decode([ConditionsRule].self, forKey: .rules))
        previewMode = try container.decodeIfPresent(Bool.self, forKey: .previewMode) ?? false
        monochrome = try container.decodeIfPresent(Bool.self, forKey: .monochrome) ?? false
        useCurrentLocation = try container.decodeIfPresent(Bool.self, forKey: .useCurrentLocation) ?? false
        weekendMode = try container.decodeIfPresent(Bool.self, forKey: .weekendMode) ?? false
        weekendStart = try container.decodeIfPresent(WeekendStartDay.self, forKey: .weekendStart) ?? .thursday
    }
}

enum PreferencesStore {
    static let key = "coast.preferences.v1"

    static func load() -> CoastPreferences {
        guard let data = UserDefaults.standard.data(forKey: key),
              let prefs = try? JSONDecoder().decode(CoastPreferences.self, from: data) else {
            return .default
        }
        return prefs
    }

    static func save(_ prefs: CoastPreferences) {
        if let data = try? JSONEncoder().encode(prefs) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
