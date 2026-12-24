import Foundation
import Observation

@Observable
final class CoastStore {
    var preferences: CoastPreferences
    var apiKeyPresent: Bool
    var weather: WeatherNow?
    var hourly: [HourlyWeather] = []
    var marine: MarineNow?
    var tideEvents: [TideEvent] = []
    var tideStation: TideStation?
    var tideAvailability: TideAvailability = .unavailable(reason: "Loading tides")
    var windows: [PlanningWindow] = []
    var warnings: [String] = []
    var isLoading = false
    var lastUpdated: Date?
    var usingSampleWeather = false

    private var tideHold: [TideEvent] = []

    init() {
        var prefs = PreferencesStore.load()
        if LaunchConfig.preview {
            prefs.previewMode = true
        }
        preferences = prefs
        apiKeyPresent = KeychainStore.read() != nil
    }

    var location: CoastLocation { preferences.location }
    var unit: TemperatureUnit { preferences.temperatureUnit }

    var upcomingTides: [TideEvent] {
        tideEvents.filter { $0.time >= Date().addingTimeInterval(-30 * 60) }.sorted { $0.time < $1.time }
    }

    var nextTide: TideEvent? { upcomingTides.first { $0.time >= Date() } }
    var followingTide: TideEvent? {
        guard let nextTide else { return nil }
        return upcomingTides.first { $0.time > nextTide.time }
    }

    var tideCurve: TideCurve? {
        TideCurveBuilder.curve(events: tideEvents, now: Date())
    }

    var solarNow: SolarPosition {
        SolarCalculator.position(at: Date(), latitude: location.latitude, longitude: location.longitude)
    }

    var solarToday: SolarDay {
        SolarCalculator.day(containing: Date(), latitude: location.latitude, longitude: location.longitude, timeZone: location.timeZone)
    }

    var temperatures: TemperatureReadings {
        Temperatures.readings(sea: marine?.seaTemperatureC, air: weather?.temperatureC, feels: weather?.feelsLikeC, windMph: weather?.windMph)
    }

    func refresh() async {
        isLoading = true
        warnings = []
        defer { isLoading = false }

        async let weatherTask = loadWeather()
        async let marineTask = loadMarine()
        async let tideTask = loadTides()
        let weatherResult = await weatherTask
        let marineResult = await marineTask
        let tideResult = await tideTask

        weather = weatherResult.current
        hourly = weatherResult.hourly
        marine = marineResult
        applyTides(tideResult)
        rebuildWindows()
        lastUpdated = Date()
    }

    func savePreferences() {
        PreferencesStore.save(preferences)
        rebuildWindows()
    }

    func setUnit(_ unit: TemperatureUnit) {
        preferences.temperatureUnit = unit
        savePreferences()
    }

    func setPreviewMode(_ enabled: Bool) {
        preferences.previewMode = enabled
        savePreferences()
        Task { await refresh() }
    }

    func saveAPIKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            KeychainStore.delete()
            apiKeyPresent = false
        } else {
            try? KeychainStore.save(trimmed)
            apiKeyPresent = KeychainStore.read() != nil
        }
        Task { await refresh() }
    }

    func selectLocation(_ location: CoastLocation) {
        preferences.location = location
        if !preferences.spots.contains(where: { $0.location.id == location.id }) {
            preferences.spots.append(
                SpotProfile(
                    id: UUID(),
                    name: location.name,
                    location: location,
                    facingDegrees: nil,
                    idealTide: .low,
                    subject: location.detail,
                    notes: ""
                )
            )
        }
        savePreferences()
        Task { await refresh() }
    }

    func updateSpot(_ spot: SpotProfile) {
        if let index = preferences.spots.firstIndex(where: { $0.id == spot.id }) {
            preferences.spots[index] = spot
        } else {
            preferences.spots.append(spot)
        }
        savePreferences()
    }

    func deleteSpot(_ spot: SpotProfile) {
        preferences.spots.removeAll { $0.id == spot.id }
        if preferences.spots.isEmpty {
            preferences.spots = [.bournemouthPier()]
        }
        savePreferences()
    }

    func updateRule(_ rule: ConditionsRule) {
        if let index = preferences.rules.firstIndex(where: { $0.id == rule.id }) {
            preferences.rules[index] = rule
            savePreferences()
        }
    }

    private func loadWeather() async -> OpenMeteoForecast {
        if LaunchConfig.preview {
            usingSampleWeather = true
            return SampleData.weather()
        }
        do {
            usingSampleWeather = false
            return try await OpenMeteoClient.weather(for: location)
        } catch {
            usingSampleWeather = true
            warnings.append("Weather unavailable, showing sample readings")
            return SampleData.weather()
        }
    }

    private func loadMarine() async -> MarineNow? {
        if LaunchConfig.preview {
            return SampleData.marine()
        }
        do {
            let marine = try await OpenMeteoClient.marine(for: location).current
            if let distance = marine?.gridDistanceKm, distance > 30 {
                warnings.append("No nearby marine grid: offshore readings withheld (more than 30 km from this location)")
            }
            return marine
        } catch {
            warnings.append("Currents unavailable, showing sample readings")
            return SampleData.marine()
        }
    }

    private func loadTides() async -> TideFetchResult {
        let key = KeychainStore.read()
        apiKeyPresent = key != nil
        if preferences.previewMode || key == nil {
            let reason = key == nil
                ? "No ADMIRALTY key yet. Sample tides keep the chart usable; add a key in Settings for live UK tides."
                : "Preview mode is on. Sample tides are shown instead of ADMIRALTY data."
            return await PreviewTideProvider(reason: reason).tides(for: location)
        }
        return await AdmiraltyTideProvider(apiKey: key).tides(for: location)
    }

    private func applyTides(_ result: TideFetchResult) {
        tideAvailability = result.availability
        tideStation = result.station
        tideEvents = result.events
        tideHold = result.events
        switch result.availability {
        case .live:
            break
        case .sample(let reason), .unavailable(let reason):
            warnings.append(reason)
        }
        _ = tideHold
    }

    private func rebuildWindows() {
        windows = ConditionsMatcher.windows(
            spots: preferences.spots,
            rules: preferences.rules,
            tides: tideEvents,
            hourly: hourly,
            now: Date()
        )
    }
}

enum LaunchConfig {
    static var arguments: [String] { ProcessInfo.processInfo.arguments }

    static var preview: Bool { arguments.contains("-preview") }

    static var screen: AppScreen {
        if let index = arguments.firstIndex(of: "-screenshot-screen"), arguments.indices.contains(index + 1) {
            return AppScreen(rawValue: arguments[index + 1]) ?? .week
        }
        return .week
    }
}

enum AppScreen: String, CaseIterable, Identifiable {
    case week
    case beach
    case spots
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: return "Week"
        case .beach: return "Beach"
        case .spots: return "Spots"
        case .settings: return "Settings"
        }
    }

    var icon: String {
        switch self {
        case .week: return "calendar"
        case .beach: return "water.waves"
        case .spots: return "mappin.and.ellipse"
        case .settings: return "gearshape"
        }
    }
}
