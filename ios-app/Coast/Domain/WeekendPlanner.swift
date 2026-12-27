import Foundation

enum WeekendStartDay: String, Codable, CaseIterable, Identifiable {
    case wednesday
    case thursday
    case friday

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wednesday: return "Wednesday"
        case .thursday: return "Thursday"
        case .friday: return "Friday"
        }
    }

    var weekday: Int {
        switch self {
        case .wednesday: return 4
        case .thursday: return 5
        case .friday: return 6
        }
    }
}

enum WeekendPlanner {
    static func isActive(now: Date, start: WeekendStartDay, calendar: Calendar = Calendar(identifier: .gregorian), timeZone: TimeZone = .current) -> Bool {
        var calendar = calendar
        calendar.timeZone = timeZone
        let weekday = calendar.component(.weekday, from: now)
        // Gregorian: 1 Sunday ... 7 Saturday
        if weekday == 1 || weekday == 7 { return true }
        return weekday >= start.weekday
    }

    static func weekendWindows(_ windows: [PlanningWindow], now: Date, timeZone: TimeZone) -> [PlanningWindow] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return windows.filter { window in
            guard window.linedUp, window.start >= now else { return false }
            let weekday = calendar.component(.weekday, from: window.start)
            return weekday == 1 || weekday == 7
        }
    }

    static func notificationID(for window: PlanningWindow) -> String {
        "weekend-\(window.id)"
    }
}
