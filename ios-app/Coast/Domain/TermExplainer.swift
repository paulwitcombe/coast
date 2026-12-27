import Foundation

enum TermExplainer: String, CaseIterable, Identifiable {
    case pressure
    case pressureTrend
    case cape
    case gusts
    case cloudLayers
    case windChill
    case azimuth
    case goldenHour
    case blueHour
    case capeStorm

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pressure: return "Barometric pressure"
        case .pressureTrend: return "Pressure trend"
        case .cape, .capeStorm: return "CAPE"
        case .gusts: return "Gusts"
        case .cloudLayers: return "Cloud layers"
        case .windChill: return "Wind chill"
        case .azimuth: return "Sun azimuth"
        case .goldenHour: return "Golden hour"
        case .blueHour: return "Blue hour"
        }
    }

    var body: String {
        switch self {
        case .pressure:
            return "Air pressure at sea level, in hectopascals. Around 1013 hPa is average. Lower pressure often comes with cloud, wind and rain; higher pressure is often quieter."
        case .pressureTrend:
            return "How pressure has moved over about three hours. A fall can mark a front or storm building. A rise after rain often means the weather is clearing."
        case .cape, .capeStorm:
            return "Convective available potential energy. Higher CAPE means the atmosphere can support stronger updraughts, which is useful when judging thunderstorm risk. It is a model value, not a promise of a storm."
        case .gusts:
            return "The strongest short burst of wind in the hour, not the average. Gusts matter for a tripod, spray, and whether a ridge or pier will feel wild."
        case .cloudLayers:
            return "Low, mid and high cloud are separate. High cloud can still give colour at sunset; thick low cloud usually kills it. Broken mid cloud is often the interesting mix."
        case .windChill:
            return "The NWS wind-chill index. It is only defined when air is at or below 10°C and wind is above 3 mph. Coast/Field shows the reading and leaves the judgement to you."
        case .azimuth:
            return "The compass bearing of the sun, 0° north, 90° east. Use it with a spot’s facing to see whether sunrise or sunset lines up with the view."
        case .goldenHour:
            return "When the sun is low, roughly between 6° above the horizon and 4° below it. Light is warmer and shadows are longer. Times come from the sun’s position, not a clock rule."
        case .blueHour:
            return "The deeper twilight just outside golden hour, about 4° to 6° below the horizon. The sky can go blue while artificial lights start to show."
        }
    }
}
