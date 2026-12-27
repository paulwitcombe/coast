import Foundation

enum SampleData {
    static func weather(now: Date = Date(), stormy: Bool = false) -> OpenMeteoForecast {
        let current = WeatherNow(
            time: now,
            temperatureC: 8.9,
            feelsLikeC: 6.6,
            windMph: stormy ? 22 : 9.4,
            windDirection: 20,
            weatherCode: stormy ? 95 : 2,
            cloudCover: stormy ? 88 : 48,
            pressureHPa: stormy ? 996 : 1021,
            gustMph: stormy ? 38 : 14,
            precipitationMm: stormy ? 3.2 : 0,
            cape: stormy ? 720 : 40,
            cloudLow: stormy ? 90 : 30,
            cloudMid: stormy ? 80 : 40,
            cloudHigh: stormy ? 60 : 55
        )
        var hourly: [HourlyWeather] = []
        for hour in 0..<(24 * 7) {
            let time = now.addingTimeInterval(Double(hour) * 3600)
            let cloud = 35 + 25 * sin(Double(hour) / 7)
            hourly.append(HourlyWeather(
                time: time,
                temperatureC: 8.5 + 1.4 * sin(Double(hour) / 5),
                windMph: 8 + 4 * abs(sin(Double(hour) / 9)),
                cloudCover: min(90, max(10, cloud)),
                weatherCode: cloud > 70 ? 3 : 2,
                pressureHPa: 1020 - Double(hour) * 0.05,
                gustMph: 12 + 3 * abs(sin(Double(hour) / 8)),
                precipitationMm: 0,
                cape: 30,
                cloudLow: 25,
                cloudMid: 40,
                cloudHigh: 50
            ))
        }
        return OpenMeteoForecast(current: current, hourly: hourly)
    }

    static func marine(now: Date = Date()) -> MarineNow {
        MarineNow(
            time: now,
            currentSpeedKn: 0.5,
            currentDirection: 53,
            waveHeightM: 0.6,
            seaTemperatureC: 11.0,
            gridLatitude: 50.70,
            gridLongitude: -1.88,
            gridDistanceKm: 1.8
        )
    }

    static func inlandMarine(now: Date = Date()) -> MarineNow {
        MarineNow(
            time: now,
            currentSpeedKn: nil,
            currentDirection: nil,
            waveHeightM: nil,
            seaTemperatureC: nil,
            gridLatitude: 51.04,
            gridLongitude: -1.79,
            gridDistanceKm: 3.2
        )
    }
}
