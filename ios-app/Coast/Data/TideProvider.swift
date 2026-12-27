import Foundation

protocol TideProvider {
    func tides(for location: CoastLocation) async -> TideFetchResult
}

struct TideFetchResult {
    var events: [TideEvent]
    var station: TideStation?
    var availability: TideAvailability
}

enum AdmiraltyAPI {
    static let base = URL(string: "https://admiraltyapi.azure-api.net/uktidalapi/api/V1/")!
    static let maxStationKm = 30.0
    static let unavailable = "Tide data temporarily unavailable"

    static func parseStations(_ data: Data) throws -> [TideStation] {
        let json = try JSONSerialization.jsonObject(with: data)
        guard let root = json as? [String: Any], let features = root["features"] as? [[String: Any]] else {
            throw CoastDataError.decoding
        }
        let stations: [TideStation] = features.compactMap { feature in
            guard let geometry = feature["geometry"] as? [String: Any],
                  let coordinates = geometry["coordinates"] as? [Any],
                  coordinates.count >= 2,
                  let lon = number(coordinates[0]),
                  let lat = number(coordinates[1]),
                  let props = feature["properties"] as? [String: Any],
                  let id = props["Id"],
                  let name = props["Name"] else { return nil }
            return TideStation(id: String(describing: id), name: String(describing: name), latitude: lat, longitude: lon, distance: 0)
        }
        if stations.isEmpty { throw CoastDataError.decoding }
        return stations
    }

    static func nearestStation(_ stations: [TideStation], latitude: Double, longitude: Double, limit: Double = maxStationKm) -> TideStation? {
        var best: TideStation?
        var bestKm: Double?
        for station in stations {
            let km = CoastMath.distanceKm(lat1: latitude, lon1: longitude, lat2: station.latitude, lon2: station.longitude)
            if bestKm == nil || km < bestKm! {
                best = station
                bestKm = km
            }
        }
        guard var best, let bestKm, bestKm <= limit else { return nil }
        best.distance = (bestKm * 10).rounded() / 10
        return best
    }

    static func parseEvents(_ data: Data) throws -> [TideEvent] {
        let json = try JSONSerialization.jsonObject(with: data)
        guard let rows = json as? [[String: Any]] else { throw CoastDataError.decoding }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        let fallback = DateFormatter()
        fallback.locale = Locale(identifier: "en_US_POSIX")
        fallback.timeZone = TimeZone(secondsFromGMT: 0)
        fallback.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        let events: [TideEvent] = rows.compactMap { row in
            let kind: TideKind?
            switch row["EventType"] as? String {
            case "HighWater": kind = .high
            case "LowWater": kind = .low
            default: kind = nil
            }
            guard let kind, let stamp = row["DateTime"] as? String, let height = number(row["Height"]) else { return nil }
            let cleaned = stamp.replacingOccurrences(of: "Z", with: "")
            let date = formatter.date(from: stamp) ?? fallback.date(from: cleaned)
            guard let date else { return nil }
            return TideEvent(time: date, kind: kind, height: (height * 100).rounded() / 100)
        }
        .sorted { $0.time < $1.time }
        if events.isEmpty { throw CoastDataError.decoding }
        return events
    }

    private static func number(_ value: Any?) -> Double? {
        if let value = value as? Double { return value }
        if let value = value as? Int { return Double(value) }
        if let value = value as? NSNumber { return value.doubleValue }
        return nil
    }
}

/// Live ADMIRALTY tides. Discovery terms forbid caching or storing, so every
/// request is live and results stay in memory only.
struct AdmiraltyTideProvider: TideProvider {
    var apiKey: String?

    func tides(for location: CoastLocation) async -> TideFetchResult {
        guard let apiKey, !apiKey.isEmpty else {
            return TideFetchResult(events: [], station: nil, availability: .unavailable(reason: CoastDataError.missingKey.localizedDescription))
        }
        let headers = ["Ocp-Apim-Subscription-Key": apiKey]
        do {
            let stationsData = try await HTTPClient.get(AdmiraltyAPI.base.appending(path: "Stations"), headers: headers, preventRedirects: true)
            let stations = try AdmiraltyAPI.parseStations(stationsData)
            guard let station = AdmiraltyAPI.nearestStation(stations, latitude: location.latitude, longitude: location.longitude) else {
                return TideFetchResult(events: [], station: nil, availability: .unavailable(reason: CoastDataError.noStation.localizedDescription))
            }
            let eventsURL = AdmiraltyAPI.base.appending(path: "Stations/\(station.id)/TidalEvents").appending(queryItems: [URLQueryItem(name: "duration", value: "7")])
            let eventsData = try await HTTPClient.get(eventsURL, headers: headers, preventRedirects: true)
            let events = try AdmiraltyAPI.parseEvents(eventsData)
            return TideFetchResult(events: events, station: station, availability: .live)
        } catch {
            return TideFetchResult(events: [], station: nil, availability: .unavailable(reason: AdmiraltyAPI.unavailable))
        }
    }
}

/// Realistic sample tides for Simulator review when no ADMIRALTY key is stored.
/// These are generated locally and labelled as sample data.
struct PreviewTideProvider: TideProvider {
    var reason: String

    func tides(for location: CoastLocation) async -> TideFetchResult {
        let events = Self.sampleEvents(around: Date(), location: location)
        let station = TideStation(id: "sample", name: "Sample station", latitude: location.latitude, longitude: location.longitude, distance: 0.9)
        return TideFetchResult(events: events, station: station, availability: .sample(reason: reason))
    }

    static func sampleEvents(around now: Date, location: CoastLocation) -> [TideEvent] {
        // Semi-diurnal pattern with Bournemouth-like heights. Anchored so a low
        // water sits near this afternoon, matching the existing Coast screenshots.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = location.timeZone
        let startOfDay = calendar.startOfDay(for: now)
        let period: TimeInterval = 12.42 * 3600
        let firstLow = startOfDay.addingTimeInterval(2.25 * 3600)
        var events: [TideEvent] = []
        var time = firstLow.addingTimeInterval(-2 * period)
        var low = true
        while time < now.addingTimeInterval(8 * 86400) {
            let height = low ? 0.55 + 0.08 * sin(time.timeIntervalSince1970 / 86400) : 2.15 + 0.12 * cos(time.timeIntervalSince1970 / 90000)
            events.append(TideEvent(time: time, kind: low ? .low : .high, height: (height * 100).rounded() / 100))
            time = time.addingTimeInterval(period / 2)
            low.toggle()
        }
        return events
    }
}

struct UnavailableTideProvider: TideProvider {
    var reason: String

    func tides(for location: CoastLocation) async -> TideFetchResult {
        TideFetchResult(events: [], station: nil, availability: .unavailable(reason: reason))
    }
}
