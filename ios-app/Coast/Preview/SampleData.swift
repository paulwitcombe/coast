import Foundation

enum SampleData {
    static func weather(now: Date = Date()) -> OpenMeteoForecast {
        let current = WeatherNow(
            time: now,
            temperatureC: 8.9,
            feelsLikeC: 6.6,
            windMph: 9.4,
            windDirection: 20,
            weatherCode: 2,
            cloudCover: 48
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
                weatherCode: cloud > 70 ? 3 : 2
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
}
