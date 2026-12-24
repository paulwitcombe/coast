import SwiftUI

struct LightBandView: View {
    var day: SolarDay
    var now: Date
    var zone: TimeZone

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { geo in
                let width = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(CoastTheme.backgroundDeep)
                    band(day.morningBlue, color: CoastTheme.blueHour, width: width)
                    band(day.eveningBlue, color: CoastTheme.blueHour, width: width)
                    band(day.morningGolden, color: CoastTheme.gold, width: width)
                    band(day.eveningGolden, color: CoastTheme.gold, width: width)
                    Circle()
                        .fill(CoastTheme.foreground)
                        .frame(width: 8, height: 8)
                        .offset(x: x(for: now, width: width) - 4)
                }
            }
            .frame(height: 12)
            HStack {
                Text("00:00")
                Spacer()
                Text("now")
                Spacer()
                Text("24:00")
            }
            .font(.coastMono(.caption2))
            .foregroundStyle(CoastTheme.muted)
        }
    }

    @ViewBuilder
    private func band(_ interval: DateInterval?, color: Color, width: CGFloat) -> some View {
        if let interval {
            let start = x(for: interval.start, width: width)
            let end = x(for: interval.end, width: width)
            Capsule()
                .fill(color)
                .frame(width: max(4, end - start), height: 12)
                .offset(x: start)
        }
    }

    private func x(for date: Date, width: CGFloat) -> CGFloat {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let start = calendar.startOfDay(for: date)
        let share = min(1, max(0, date.timeIntervalSince(start) / 86400))
        return CGFloat(share) * width
    }
}
