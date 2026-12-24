import Foundation

enum ConditionsMatcher {
    static func windows(
        spots: [SpotProfile],
        rules: [ConditionsRule],
        tides: [TideEvent],
        hourly: [HourlyWeather],
        now: Date,
        days: Int = 7
    ) -> [PlanningWindow] {
        let enabled = rules.filter(\.enabled)
        guard !enabled.isEmpty else { return [] }
        var result: [PlanningWindow] = []
        for spot in spots {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = spot.location.timeZone
            for offset in 0..<days {
                guard let dayDate = calendar.date(byAdding: .day, value: offset, to: now) else { continue }
                let solar = SolarCalculator.day(
                    containing: dayDate,
                    latitude: spot.location.latitude,
                    longitude: spot.location.longitude,
                    timeZone: spot.location.timeZone
                )
                let candidates: [(LightWindowKind, DateInterval?)] = [
                    (.goldenHour, solar.morningGolden),
                    (.goldenHour, solar.eveningGolden),
                    (.blueHour, solar.morningBlue),
                    (.blueHour, solar.eveningBlue)
                ]
                for (light, interval) in candidates {
                    guard let interval, interval.end > now else { continue }
                    if light == .goldenHour && !enabled.contains(where: { $0.kind == .goldenHour || $0.kind == .facingAlignment || $0.kind == .tideState || $0.kind == .cloudCover || $0.kind == .wind }) {
                        continue
                    }
                    if light == .blueHour && !enabled.contains(where: { $0.kind == .blueHour }) {
                        continue
                    }
                    let midpoint = interval.start.addingTimeInterval(interval.duration / 2)
                    let window = evaluate(
                        spot: spot,
                        rules: enabled,
                        light: light,
                        interval: interval,
                        at: midpoint,
                        tides: tides,
                        hourly: hourly
                    )
                    result.append(window)
                }
            }
        }
        return result.sorted { lhs, rhs in
            if lhs.linedUp != rhs.linedUp { return lhs.linedUp && !rhs.linedUp }
            if lhs.linedUpCount != rhs.linedUpCount { return lhs.linedUpCount > rhs.linedUpCount }
            return lhs.start < rhs.start
        }
    }

    static func evaluate(
        spot: SpotProfile,
        rules: [ConditionsRule],
        light: LightWindowKind,
        interval: DateInterval,
        at time: Date,
        tides: [TideEvent],
        hourly: [HourlyWeather]
    ) -> PlanningWindow {
        let tideState = TideCurveBuilder.state(at: time, events: tides)
        let tideHeight = TideCurveBuilder.height(at: time, events: tides)
        let sun = SolarCalculator.position(at: time, latitude: spot.location.latitude, longitude: spot.location.longitude)
        let weather = nearestHour(hourly, to: time)
        let checks = rules.filter(\.enabled).map { rule in
            check(rule: rule, spot: spot, light: light, interval: interval, tideState: tideState, sun: sun, weather: weather)
        }
        let stamp = ISO8601DateFormatter().string(from: interval.start)
        return PlanningWindow(
            id: "\(spot.id.uuidString)-\(light.rawValue)-\(stamp)",
            spot: spot,
            start: interval.start,
            end: interval.end,
            light: light,
            checks: checks,
            tideHeight: tideHeight,
            tideState: tideState,
            sunAzimuth: sun.azimuth,
            cloudCover: weather?.cloudCover,
            windMph: weather?.windMph
        )
    }

    static func check(
        rule: ConditionsRule,
        spot: SpotProfile,
        light: LightWindowKind,
        interval: DateInterval,
        tideState: TideState?,
        sun: SolarPosition,
        weather: HourlyWeather?
    ) -> ConditionCheck {
        switch rule.kind {
        case .tideState:
            let wanted = rule.tideState ?? spot.idealTide ?? .low
            let linedUp = tideState == wanted || matchesBroadTide(wanted: wanted, actual: tideState)
            return ConditionCheck(kind: .tideState, linedUp: linedUp, detail: tideState.map { "Tide \($0.title.lowercased())" } ?? "Tide unknown")
        case .goldenHour:
            let linedUp = light == .goldenHour
            return ConditionCheck(kind: .goldenHour, linedUp: linedUp, detail: linedUp ? "Golden hour" : "Outside golden hour")
        case .blueHour:
            let linedUp = light == .blueHour
            return ConditionCheck(kind: .blueHour, linedUp: linedUp, detail: linedUp ? "Blue hour" : "Outside blue hour")
        case .cloudCover:
            let minCloud = rule.cloudMin ?? 20
            let maxCloud = rule.cloudMax ?? 75
            if let cloud = weather?.cloudCover {
                let linedUp = cloud >= minCloud && cloud <= maxCloud
                return ConditionCheck(kind: .cloudCover, linedUp: linedUp, detail: String(format: "Cloud %.0f%%", cloud))
            }
            return ConditionCheck(kind: .cloudCover, linedUp: false, detail: "Cloud unknown")
        case .wind:
            let maxWind = rule.maxWindMph ?? 18
            if let wind = weather?.windMph {
                return ConditionCheck(kind: .wind, linedUp: wind <= maxWind, detail: String(format: "Wind %.0f mph", wind))
            }
            return ConditionCheck(kind: .wind, linedUp: false, detail: "Wind unknown")
        case .facingAlignment:
            guard let facing = spot.facingDegrees else {
                return ConditionCheck(kind: .facingAlignment, linedUp: false, detail: "No facing set")
            }
            let tolerance = rule.facingToleranceDegrees ?? 25
            let delta = CoastMath.angularDifference(sun.azimuth, facing)
            return ConditionCheck(
                kind: .facingAlignment,
                linedUp: delta <= tolerance,
                detail: String(format: "Sun %@ · %.0f° off", CoastMath.bearing(sun.azimuth), delta)
            )
        }
    }

    private static func matchesBroadTide(wanted: TideState, actual: TideState?) -> Bool {
        guard let actual else { return false }
        switch wanted {
        case .rising: return actual == .rising || actual == .low
        case .falling: return actual == .falling || actual == .high
        default: return false
        }
    }

    private static func nearestHour(_ hourly: [HourlyWeather], to time: Date) -> HourlyWeather? {
        hourly.min { abs($0.time.timeIntervalSince(time)) < abs($1.time.timeIntervalSince(time)) }
    }
}
