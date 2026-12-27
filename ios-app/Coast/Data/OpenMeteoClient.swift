import Foundation

struct OpenMeteoForecast {
    var current: WeatherNow?
    var hourly: [HourlyWeather]
}

struct OpenMeteoMarine {
    var current: MarineNow?
}

enum OpenMeteoClient {
    static func weather(for location: CoastLocation) async throws -> OpenMeteoForecast {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(location.latitude)),
            URLQueryItem(name: "longitude", value: String(location.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,wind_speed_10m,wind_direction_10m,weather_code,cloud_cover,pressure_msl,wind_gusts_10m,precipitation,cape,cloud_cover_low,cloud_cover_mid,cloud_cover_high"),
            URLQueryItem(name: "hourly", value: "temperature_2m,wind_speed_10m,weather_code,cloud_cover,pressure_msl,wind_gusts_10m,precipitation,cape,cloud_cover_low,cloud_cover_mid,cloud_cover_high"),
            URLQueryItem(name: "wind_speed_unit", value: "mph"),
            URLQueryItem(name: "temperature_unit", value: "celsius"),
            URLQueryItem(name: "timeformat", value: "unixtime"),
            URLQueryItem(name: "forecast_days", value: "7")
        ]
        let data = try await HTTPClient.get(components.url!)
        return try parseWeather(data)
    }

    static func marine(for location: CoastLocation) async throws -> OpenMeteoMarine {
        var components = URLComponents(string: "https://marine-api.open-meteo.com/v1/marine")!
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(location.marineLatitude)),
            URLQueryItem(name: "longitude", value: String(location.marineLongitude)),
            URLQueryItem(name: "current", value: "ocean_current_velocity,ocean_current_direction,wave_height,sea_surface_temperature"),
            URLQueryItem(name: "hourly", value: "ocean_current_velocity,ocean_current_direction"),
            URLQueryItem(name: "timeformat", value: "unixtime"),
            URLQueryItem(name: "forecast_days", value: "2")
        ]
        let data = try await HTTPClient.get(components.url!)
        return try parseMarine(data, location: location)
    }

    static func parseWeather(_ data: Data) throws -> OpenMeteoForecast {
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let json, let current = json["current"] as? [String: Any], let time = number(current["time"]) else {
            throw CoastDataError.decoding
        }
        let units = json["current_units"] as? [String: Any] ?? [:]
        let now = WeatherNow(
            time: Date(timeIntervalSince1970: time),
            temperatureC: units["temperature_2m"] as? String == "°C" ? number(current["temperature_2m"]) : nil,
            feelsLikeC: units["apparent_temperature"] as? String == "°C" ? number(current["apparent_temperature"]) : nil,
            windMph: ["mp/h", "mph"].contains(units["wind_speed_10m"] as? String ?? "") ? number(current["wind_speed_10m"]) : nil,
            windDirection: number(current["wind_direction_10m"]),
            weatherCode: int(current["weather_code"]),
            cloudCover: number(current["cloud_cover"]),
            pressureHPa: number(current["pressure_msl"]),
            gustMph: ["mp/h", "mph"].contains(units["wind_gusts_10m"] as? String ?? "") ? number(current["wind_gusts_10m"]) : number(current["wind_gusts_10m"]),
            precipitationMm: number(current["precipitation"]),
            cape: number(current["cape"]),
            cloudLow: number(current["cloud_cover_low"]),
            cloudMid: number(current["cloud_cover_mid"]),
            cloudHigh: number(current["cloud_cover_high"])
        )
        var hourly: [HourlyWeather] = []
        if let hours = json["hourly"] as? [String: Any], let times = hours["time"] as? [Any] {
            let temps = hours["temperature_2m"] as? [Any] ?? []
            let winds = hours["wind_speed_10m"] as? [Any] ?? []
            let clouds = hours["cloud_cover"] as? [Any] ?? []
            let codes = hours["weather_code"] as? [Any] ?? []
            let pressures = hours["pressure_msl"] as? [Any] ?? []
            let gusts = hours["wind_gusts_10m"] as? [Any] ?? []
            let precip = hours["precipitation"] as? [Any] ?? []
            let capes = hours["cape"] as? [Any] ?? []
            let lows = hours["cloud_cover_low"] as? [Any] ?? []
            let mids = hours["cloud_cover_mid"] as? [Any] ?? []
            let highs = hours["cloud_cover_high"] as? [Any] ?? []
            for (index, stamp) in times.enumerated() {
                guard let time = number(stamp) else { continue }
                hourly.append(HourlyWeather(
                    time: Date(timeIntervalSince1970: time),
                    temperatureC: index < temps.count ? number(temps[index]) : nil,
                    windMph: index < winds.count ? number(winds[index]) : nil,
                    cloudCover: index < clouds.count ? number(clouds[index]) : nil,
                    weatherCode: index < codes.count ? int(codes[index]) : nil,
                    pressureHPa: index < pressures.count ? number(pressures[index]) : nil,
                    gustMph: index < gusts.count ? number(gusts[index]) : nil,
                    precipitationMm: index < precip.count ? number(precip[index]) : nil,
                    cape: index < capes.count ? number(capes[index]) : nil,
                    cloudLow: index < lows.count ? number(lows[index]) : nil,
                    cloudMid: index < mids.count ? number(mids[index]) : nil,
                    cloudHigh: index < highs.count ? number(highs[index]) : nil
                ))
            }
        }
        return OpenMeteoForecast(current: now, hourly: hourly)
    }

    static func parseMarine(_ data: Data, location: CoastLocation) throws -> OpenMeteoMarine {
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let json, let current = json["current"] as? [String: Any], let time = number(current["time"]) else {
            throw CoastDataError.decoding
        }
        let units = json["current_units"] as? [String: Any] ?? [:]
        let gridLat = number(json["latitude"])
        let gridLon = number(json["longitude"])
        var distance: Double?
        if let gridLat, let gridLon {
            distance = (CoastMath.distanceKm(lat1: location.latitude, lon1: location.longitude, lat2: gridLat, lon2: gridLon) * 10).rounded() / 10
        }
        let nearby = distance == nil || distance! <= 30
        let speed = nearby ? CoastMath.knots(number(current["ocean_current_velocity"]), unit: units["ocean_current_velocity"] as? String) : nil
        let marine = MarineNow(
            time: Date(timeIntervalSince1970: time),
            currentSpeedKn: speed,
            currentDirection: nearby && (speed ?? 0) > 0 ? number(current["ocean_current_direction"]) : nil,
            waveHeightM: nearby ? number(current["wave_height"]) : nil,
            seaTemperatureC: nearby && units["sea_surface_temperature"] as? String == "°C" ? number(current["sea_surface_temperature"]) : nil,
            gridLatitude: gridLat,
            gridLongitude: gridLon,
            gridDistanceKm: distance
        )
        return OpenMeteoMarine(current: nearby ? marine : MarineNow(time: marine.time, currentSpeedKn: nil, currentDirection: nil, waveHeightM: nil, seaTemperatureC: nil, gridLatitude: gridLat, gridLongitude: gridLon, gridDistanceKm: distance))
    }

    private static func number(_ value: Any?) -> Double? {
        if let value = value as? Double { return value }
        if let value = value as? Int { return Double(value) }
        if let value = value as? NSNumber { return value.doubleValue }
        return nil
    }

    private static func int(_ value: Any?) -> Int? {
        if let value = value as? Int { return value }
        if let value = value as? NSNumber { return value.intValue }
        return nil
    }
}

enum GeocodingClient {
    static func search(_ query: String) async throws -> [CoastLocation] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { throw CoastDataError.decoding }
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        components.queryItems = [
            URLQueryItem(name: "name", value: trimmed),
            URLQueryItem(name: "count", value: "8"),
            URLQueryItem(name: "language", value: "en"),
            URLQueryItem(name: "format", value: "json")
        ]
        let data = try await HTTPClient.get(components.url!)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let results = json?["results"] as? [[String: Any]] ?? []
        return results.compactMap(location(from:))
    }

    static func location(from item: [String: Any]) -> CoastLocation? {
        guard let name = item["name"] as? String,
              let latitude = number(item["latitude"]),
              let longitude = number(item["longitude"]),
              let timezone = item["timezone"] as? String else { return nil }
        if name.lowercased() == "bournemouth",
           abs(latitude - CoastLocation.bournemouth.latitude) < 0.05,
           abs(longitude - CoastLocation.bournemouth.longitude) < 0.05 {
            return .bournemouth
        }
        let country = CoastMath.countryAbbreviation(item["country_code"] as? String)
        let detail = (item["admin1"] as? String) ?? (item["country"] as? String) ?? "Coastal conditions"
        return CoastLocation(
            name: name,
            detail: detail,
            country: country,
            latitude: latitude,
            longitude: longitude,
            marineLatitude: latitude,
            marineLongitude: longitude,
            timezone: timezone
        )
    }

    private static func number(_ value: Any?) -> Double? {
        if let value = value as? Double { return value }
        if let value = value as? Int { return Double(value) }
        if let value = value as? NSNumber { return value.doubleValue }
        return nil
    }
}
