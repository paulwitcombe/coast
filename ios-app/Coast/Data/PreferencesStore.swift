import Foundation

struct CoastPreferences: Codable, Equatable {
    var location: CoastLocation
    var temperatureUnit: TemperatureUnit
    var spots: [SpotProfile]
    var rules: [ConditionsRule]
    var previewMode: Bool

    static let `default` = CoastPreferences(
        location: .bournemouth,
        temperatureUnit: .celsius,
        spots: [.bournemouthPier()],
        rules: ConditionsRule.defaults(),
        previewMode: false
    )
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
