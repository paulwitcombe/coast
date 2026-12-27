import Foundation

enum StormPhase: String, Codable, CaseIterable, Identifiable {
    case quiet
    case building
    case storm
    case clearing

    var id: String { rawValue }

    var title: String {
        switch self {
        case .quiet: return "Quiet"
        case .building: return "Building"
        case .storm: return "Storm"
        case .clearing: return "Clearing"
        }
    }
}

enum PressureTrend: String, Codable, Equatable {
    case rising
    case falling
    case steady

    var title: String {
        switch self {
        case .rising: return "Rising"
        case .falling: return "Falling"
        case .steady: return "Steady"
        }
    }
}

struct StormSnapshot: Equatable {
    var phase: StormPhase
    var pressureHPa: Double?
    var pressureTrend: PressureTrend
    var pressureChangeHPa: Double?
    var gustMph: Double?
    var precipitationMm: Double?
    var cape: Double?
    var weatherCode: Int?
    var cloudLow: Double?
    var cloudMid: Double?
    var cloudHigh: Double?
    var summary: String
}

enum StormOutlook {
    static func snapshot(now: WeatherNow?, hourly: [HourlyWeather], at time: Date = Date()) -> StormSnapshot {
        let hour = nearest(hourly, to: time)
        let useNow = now != nil && abs((now?.time ?? time).timeIntervalSince(time)) <= 2 * 3600
        let pressure = (useNow ? now?.pressureHPa : nil) ?? hour?.pressureHPa ?? now?.pressureHPa
        let trend = pressureTrend(hourly: hourly, at: time)
        let gust = (useNow ? now?.gustMph : nil) ?? hour?.gustMph ?? now?.gustMph
        let precip = (useNow ? now?.precipitationMm : nil) ?? hour?.precipitationMm ?? now?.precipitationMm
        let cape = (useNow ? now?.cape : nil) ?? hour?.cape ?? now?.cape
        let code = (useNow ? now?.weatherCode : nil) ?? hour?.weatherCode ?? now?.weatherCode
        let cloudLow = (useNow ? now?.cloudLow : nil) ?? hour?.cloudLow ?? now?.cloudLow
        let cloudMid = (useNow ? now?.cloudMid : nil) ?? hour?.cloudMid ?? now?.cloudMid
        let cloudHigh = (useNow ? now?.cloudHigh : nil) ?? hour?.cloudHigh ?? now?.cloudHigh
        let phase = phase(
            weatherCode: code,
            precipitationMm: precip,
            gustMph: gust,
            cape: cape,
            pressureTrend: trend.trend,
            cloudLow: cloudLow,
            cloudMid: cloudMid,
            previousPrecip: previousPrecipitation(hourly: hourly, before: time)
        )
        return StormSnapshot(
            phase: phase,
            pressureHPa: pressure,
            pressureTrend: trend.trend,
            pressureChangeHPa: trend.change,
            gustMph: gust,
            precipitationMm: precip,
            cape: cape,
            weatherCode: code,
            cloudLow: cloudLow,
            cloudMid: cloudMid,
            cloudHigh: cloudHigh,
            summary: summary(phase: phase, trend: trend.trend, gust: gust, cape: cape)
        )
    }

    static func phase(
        weatherCode: Int?,
        precipitationMm: Double?,
        gustMph: Double?,
        cape: Double?,
        pressureTrend: PressureTrend,
        cloudLow: Double?,
        cloudMid: Double?,
        previousPrecip: Double?
    ) -> StormPhase {
        if isThunder(weatherCode) || (precipitationMm ?? 0) >= 2.5 || ((gustMph ?? 0) >= 35 && (precipitationMm ?? 0) >= 0.4) {
            return .storm
        }
        if (previousPrecip ?? 0) >= 0.8 && (precipitationMm ?? 0) < 0.3 && pressureTrend == .rising {
            return .clearing
        }
        let heavyCloud = (cloudLow ?? 0) >= 70 || (cloudMid ?? 0) >= 70
        if pressureTrend == .falling && ((gustMph ?? 0) >= 22 || (cape ?? 0) >= 400 || heavyCloud) {
            return .building
        }
        return .quiet
    }

    static func pressureTrend(hourly: [HourlyWeather], at time: Date) -> (trend: PressureTrend, change: Double?) {
        let sorted = hourly.sorted { $0.time < $1.time }
        guard let current = nearest(sorted, to: time)?.pressureHPa else {
            return (.steady, nil)
        }
        let earlier = sorted.last { $0.time <= time.addingTimeInterval(-3 * 3600) }?.pressureHPa
            ?? sorted.first { $0.time >= time.addingTimeInterval(-3 * 3600) }?.pressureHPa
        guard let earlier else { return (.steady, nil) }
        let change = current - earlier
        if change <= -1.5 { return (.falling, change) }
        if change >= 1.5 { return (.rising, change) }
        return (.steady, change)
    }

    static func isThunder(_ code: Int?) -> Bool {
        guard let code else { return false }
        return [95, 96, 99].contains(code)
    }

    private static func previousPrecipitation(hourly: [HourlyWeather], before time: Date) -> Double? {
        hourly.filter { $0.time < time && $0.time >= time.addingTimeInterval(-4 * 3600) }
            .compactMap(\.precipitationMm)
            .max()
    }

    private static func nearest(_ hourly: [HourlyWeather], to time: Date) -> HourlyWeather? {
        hourly.min { abs($0.time.timeIntervalSince(time)) < abs($1.time.timeIntervalSince(time)) }
    }

    private static func summary(phase: StormPhase, trend: PressureTrend, gust: Double?, cape: Double?) -> String {
        switch phase {
        case .quiet:
            return "No storm signal in the current model hour."
        case .building:
            return "Pressure is falling and the air is turning unsettled. Watch gusts and mid-level cloud."
        case .storm:
            return "Storm conditions in the model: thunder, heavy rain, or strong gusts."
        case .clearing:
            return "Rain is easing and pressure is rising. Clearing light can follow."
        }
    }
}

enum SiteKind: String, Codable, Equatable {
    case coastal
    case inland

    var liveTitle: String { self == .coastal ? "ON THE BEACH" : "ON LOCATION" }
    var liveTab: String { self == .coastal ? "Beach" : "Live" }
}

enum SiteClassifier {
    static func kind(marine: MarineNow?, tideStation: TideStation?) -> SiteKind {
        let nearby = (marine?.gridDistanceKm ?? 999) <= 30
        let hasMarine = marine?.waveHeightM != nil || marine?.seaTemperatureC != nil || marine?.currentSpeedKn != nil
        if nearby && hasMarine { return .coastal }
        if tideStation != nil && tideStation?.id != "sample" { return .coastal }
        if nearby && hasMarine == false && marine != nil { return .inland }
        if marine == nil && tideStation == nil { return .inland }
        return hasMarine ? .coastal : .inland
    }
}
