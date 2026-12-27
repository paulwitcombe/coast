import Foundation

enum SolarCalculator {
    static func position(at date: Date, latitude: Double, longitude: Double) -> SolarPosition {
        let jd = julianDay(date)
        let n = jd - 2451545.0
        let L = wrapDegrees(280.460 + 0.9856474 * n)
        let g = wrapDegrees(357.528 + 0.9856003 * n) * .pi / 180
        let lambda = (L + 1.915 * sin(g) + 0.020 * sin(2 * g)) * .pi / 180
        let epsilon = (23.439 - 0.0000004 * n) * .pi / 180
        let rightAscension = atan2(cos(epsilon) * sin(lambda), cos(lambda))
        let declination = asin(sin(epsilon) * sin(lambda))
        let gmst = wrapHours(18.697374558 + 24.06570982441908 * n)
        let lmst = wrapHours(gmst + longitude / 15)
        var hourAngle = lmst * 15 * .pi / 180 - rightAscension
        hourAngle = atan2(sin(hourAngle), cos(hourAngle))
        let lat = latitude * .pi / 180
        let elevation = asin(sin(lat) * sin(declination) + cos(lat) * cos(declination) * cos(hourAngle))
        let azimuth = atan2(-sin(hourAngle), tan(declination) * cos(lat) - sin(lat) * cos(hourAngle))
        return SolarPosition(
            azimuth: wrapDegrees(azimuth * 180 / .pi),
            elevation: elevation * 180 / .pi
        )
    }

    static func day(containing date: Date, latitude: Double, longitude: Double, timeZone: TimeZone) -> SolarDay {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86400)
        return SolarDay(
            sunrise: crossing(target: -0.833, rising: true, from: start, to: end, latitude: latitude, longitude: longitude),
            sunset: crossing(target: -0.833, rising: false, from: start, to: end, latitude: latitude, longitude: longitude),
            morningGolden: interval(fromElevation: -4, rising: true, toElevation: 6, risingEnd: true, from: start, to: end, latitude: latitude, longitude: longitude),
            eveningGolden: interval(fromElevation: 6, rising: false, toElevation: -4, risingEnd: false, from: start, to: end, latitude: latitude, longitude: longitude),
            morningBlue: interval(fromElevation: -6, rising: true, toElevation: -4, risingEnd: true, from: start, to: end, latitude: latitude, longitude: longitude),
            eveningBlue: interval(fromElevation: -4, rising: false, toElevation: -6, risingEnd: false, from: start, to: end, latitude: latitude, longitude: longitude)
        )
    }

    static func nextGoldenHour(after date: Date, latitude: Double, longitude: Double, timeZone: TimeZone) -> DateInterval? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        for offset in 0..<3 {
            guard let dayDate = calendar.date(byAdding: .day, value: offset, to: date) else { continue }
            let solar = day(containing: dayDate, latitude: latitude, longitude: longitude, timeZone: timeZone)
            for window in [solar.morningGolden, solar.eveningGolden].compactMap({ $0 }) {
                if window.end > date { return window }
            }
        }
        return nil
    }

    private static func interval(fromElevation startElevation: Double, rising: Bool, toElevation endElevation: Double, risingEnd: Bool, from: Date, to: Date, latitude: Double, longitude: Double) -> DateInterval? {
        guard let start = crossing(target: startElevation, rising: rising, from: from, to: to, latitude: latitude, longitude: longitude),
              let end = crossing(target: endElevation, rising: risingEnd, from: from, to: to, latitude: latitude, longitude: longitude),
              end > start else { return nil }
        return DateInterval(start: start, end: end)
    }

    private static func crossing(target: Double, rising: Bool, from: Date, to: Date, latitude: Double, longitude: Double) -> Date? {
        let step: TimeInterval = 60
        var previousTime = from
        var previous = position(at: from, latitude: latitude, longitude: longitude).elevation
        var time = from.addingTimeInterval(step)
        while time <= to {
            let elevation = position(at: time, latitude: latitude, longitude: longitude).elevation
            let crossed = rising ? (previous < target && elevation >= target) : (previous > target && elevation <= target)
            if crossed {
                return interpolate(previousTime: previousTime, previous: previous, time: time, elevation: elevation, target: target)
            }
            previousTime = time
            previous = elevation
            time = time.addingTimeInterval(step)
        }
        return nil
    }

    private static func interpolate(previousTime: Date, previous: Double, time: Date, elevation: Double, target: Double) -> Date {
        let span = elevation - previous
        guard abs(span) > 0.0001 else { return time }
        let share = (target - previous) / span
        return previousTime.addingTimeInterval(time.timeIntervalSince(previousTime) * share)
    }

    private static func julianDay(_ date: Date) -> Double {
        date.timeIntervalSince1970 / 86400 + 2440587.5
    }

    private static func wrapDegrees(_ value: Double) -> Double {
        let wrapped = value.truncatingRemainder(dividingBy: 360)
        return wrapped < 0 ? wrapped + 360 : wrapped
    }

    private static func wrapHours(_ value: Double) -> Double {
        let wrapped = value.truncatingRemainder(dividingBy: 24)
        return wrapped < 0 ? wrapped + 24 : wrapped
    }
}
