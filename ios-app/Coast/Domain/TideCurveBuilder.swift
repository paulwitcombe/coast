import Foundation

enum TideCurveBuilder {
    /// Cosine interpolation between published highs and lows, matching Coast's existing chart.
    static func height(at time: Date, events: [TideEvent]) -> Double? {
        let events = events.sorted { $0.time < $1.time }
        for (a, b) in zip(events, events.dropFirst()) where a.time <= time && time <= b.time {
            let span = b.time.timeIntervalSince(a.time)
            guard span > 0 else { return a.height }
            let share = (1 - cos(.pi * time.timeIntervalSince(a.time) / span)) / 2
            return a.height + (b.height - a.height) * share
        }
        return nil
    }

    static func curve(events: [TideEvent], now: Date, before: TimeInterval = 6 * 3600, after: TimeInterval = 18 * 3600, step: TimeInterval = 900) -> TideCurve? {
        let events = events.sorted { $0.time < $1.time }
        let start = now.addingTimeInterval(-before)
        let span = before + after
        var points: [TideCurve.Point] = []
        var t = start
        var index = 0
        while t <= start.addingTimeInterval(span) + 0.1 {
            if let height = height(at: t, events: events) {
                let x = (Double(index) * step / span * 10_000).rounded() / 10_000
                points.append(.init(x: x, height: (height * 1000).rounded() / 1000))
            }
            index += 1
            t = start.addingTimeInterval(Double(index) * step)
        }
        guard points.count >= 2 else { return nil }
        let heights = points.map(\.height)
        let markers = events.compactMap { event -> TideCurve.Marker? in
            guard event.time >= start && event.time <= start.addingTimeInterval(span) else { return nil }
            let x = (event.time.timeIntervalSince(start) / span * 10_000).rounded() / 10_000
            return .init(x: x, kind: event.kind)
        }
        return TideCurve(
            points: points,
            low: heights.min() ?? 0,
            high: heights.max() ?? 0,
            now: ((before / span) * 10_000).rounded() / 10_000,
            events: markers
        )
    }

    static func state(at time: Date, events: [TideEvent]) -> TideState? {
        let events = events.sorted { $0.time < $1.time }
        guard let height = height(at: time, events: events) else { return nil }
        if let nearest = events.min(by: { abs($0.time.timeIntervalSince(time)) < abs($1.time.timeIntervalSince(time)) }),
           abs(nearest.time.timeIntervalSince(time)) <= 90 * 60 {
            return nearest.kind == .low ? .low : .high
        }
        guard let previous = events.last(where: { $0.time <= time }),
              let next = events.first(where: { $0.time > time }) else {
            return .mid
        }
        if previous.kind == .low && next.kind == .high { return height < ((previous.height + next.height) / 2) ? .rising : .mid }
        if previous.kind == .high && next.kind == .low { return height > ((previous.height + next.height) / 2) ? .falling : .mid }
        return .mid
    }
}
