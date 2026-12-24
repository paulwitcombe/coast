import SwiftUI

struct LiveBeachView: View {
    @Environment(CoastStore.self) private var store
    @State private var showSearch = false
    @State private var now = Date()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    locationHeader
                    currentBlock
                    tideBlock
                    lightBlock
                    temperaturesBlock
                    weatherBlock
                    notes
                }
                .padding(16)
                .padding(.bottom, 28)
            }
            .background(CoastTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("ON THE BEACH")
                        .font(.coastMono(.headline, weight: .bold))
                        .foregroundStyle(CoastTheme.sea)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Refresh") { Task { await store.refresh() } }
                        .font(.coastMono(.caption, weight: .semibold))
                        .foregroundStyle(CoastTheme.accent)
                }
            }
            .sheet(isPresented: $showSearch) {
                LocationSearchView()
                    .environment(store)
            }
            .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { value in
                now = value
            }
        }
    }

    private var locationHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            CoastLabel(text: "COAST")
            Text(store.location.label)
                .font(.coastMono(.footnote))
                .foregroundStyle(CoastTheme.muted)
            HStack(spacing: 12) {
                Text("★ Saved")
                Button("Change location") { showSearch = true }
            }
            .font(.coastMono(.caption, weight: .semibold))
            .foregroundStyle(CoastTheme.accent)
        }
    }

    private var currentBlock: some View {
        CoastCard(title: "OFFSHORE CURRENT") {
            HStack(alignment: .center, spacing: 16) {
                CurrentCompassView(direction: store.marine?.currentDirection, speed: store.marine?.currentSpeedKn)
                VStack(alignment: .leading, spacing: 4) {
                    Text(CoastFormat.knots(store.marine?.currentSpeedKn))
                        .font(.coastMono(size: 34, weight: .bold))
                        .foregroundStyle(CoastTheme.sea)
                    if let direction = store.marine?.currentDirection {
                        Text("Flowing to \(CoastMath.bearing(direction)) · \(Int(direction.rounded()))°")
                            .font(.coastMono(.footnote, weight: .semibold))
                            .foregroundStyle(CoastTheme.foreground)
                    } else {
                        Text("Direction unavailable")
                            .font(.coastMono(.footnote))
                            .foregroundStyle(CoastTheme.muted)
                    }
                    if (store.marine?.currentSpeedKn ?? 1) < 0.3 {
                        Text("Near slack water · direction unsettled")
                            .font(.coastMono(.caption2))
                            .foregroundStyle(CoastTheme.muted)
                    }
                    Text("Model time \(CoastFormat.clock(store.marine?.time, zone: store.location.timeZone))")
                        .font(.coastMono(.caption2))
                        .foregroundStyle(CoastTheme.muted)
                }
            }
        }
    }

    private var tideBlock: some View {
        CoastCard(title: "NEXT TIDE") {
            if let next = store.nextTide {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(next.kind.arrow)
                    Text("\(next.kind.title) \(CoastFormat.clock(next.time, zone: store.location.timeZone))")
                }
                .font(.coastMono(size: 28, weight: .bold))
                .foregroundStyle(CoastTheme.sea)
                Text("\(CoastMath.countdown(seconds: next.time.timeIntervalSince(now))) · \(CoastFormat.metres(next.height))")
                    .font(.coastMono(.subheadline, weight: .semibold))
                    .foregroundStyle(CoastTheme.foreground)
                if let following = store.followingTide {
                    Text("Then \(following.kind.title.lowercased()) \(CoastFormat.clock(following.time, zone: store.location.timeZone)) · \(CoastFormat.metres(following.height))")
                        .font(.coastMono(.caption))
                        .foregroundStyle(CoastTheme.muted)
                }
            } else {
                Text(tideEmptyText)
                    .font(.coastMono(.footnote))
                    .foregroundStyle(CoastTheme.muted)
            }
            if let curve = store.tideCurve {
                TideCurveView(curve: curve)
            }
            if let station = store.tideStation {
                Text("Station: \(station.name) · \(String(format: "%.1f", station.distance)) km")
                    .font(.coastMono(.caption2))
                    .foregroundStyle(CoastTheme.muted)
            }
        }
    }

    private var lightBlock: some View {
        let solar = store.solarToday
        let position = store.solarNow
        let nextGolden = SolarCalculator.nextGoldenHour(after: now, latitude: store.location.latitude, longitude: store.location.longitude, timeZone: store.location.timeZone)
        return CoastCard(title: "LIGHT") {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(format: "%.0f°", position.elevation))
                        .font(.coastMono(size: 28, weight: .bold))
                        .foregroundStyle(elevationColor(position.elevation))
                    Text("Sun elevation")
                        .font(.coastMono(.caption2))
                        .foregroundStyle(CoastTheme.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(CoastMath.bearing(position.azimuth)) \(Int(position.azimuth.rounded()))°")
                        .font(.coastMono(size: 22, weight: .bold))
                        .foregroundStyle(CoastTheme.foreground)
                    Text("Azimuth")
                        .font(.coastMono(.caption2))
                        .foregroundStyle(CoastTheme.muted)
                }
            }
            LightBandView(day: solar, now: now, zone: store.location.timeZone)
            lightRow("Sunrise", CoastFormat.clock(solar.sunrise, zone: store.location.timeZone), color: CoastTheme.gold)
            lightRow("Sunset", CoastFormat.clock(solar.sunset, zone: store.location.timeZone), color: CoastTheme.gold)
            lightRow("Golden hour", range(solar.eveningGolden ?? solar.morningGolden), color: CoastTheme.gold)
            lightRow("Blue hour", range(solar.eveningBlue ?? solar.morningBlue), color: CoastTheme.blueHour)
            if let nextGolden {
                let label = nextGolden.contains(now) ? "Golden hour now" : "Golden hour \(CoastMath.countdown(seconds: nextGolden.start.timeIntervalSince(now)))"
                Text(label)
                    .font(.coastMono(.subheadline, weight: .bold))
                    .foregroundStyle(CoastTheme.gold)
            }
        }
    }

    private var temperaturesBlock: some View {
        let readings = store.temperatures
        return CoastCard(title: "TEMPERATURES") {
            HStack {
                tempCell("SEA", readings.sea)
                tempCell("AIR", readings.air)
            }
            HStack {
                tempCell("FEELS LIKE", readings.feels)
                tempCell("WIND CHILL", readings.windChill)
            }
            Text("Sea is an offshore model estimate and can differ at the beach. Wind chill is shown only at air ≤10°C with wind >3 mph.")
                .font(.coastMono(.caption2))
                .foregroundStyle(CoastTheme.muted)
        }
    }

    private var weatherBlock: some View {
        CoastCard(title: "WEATHER") {
            HStack(alignment: .top) {
                weatherCell("WEATHER", store.unit.display(store.weather?.temperatureC), CoastMath.weatherSummary(store.weather?.weatherCode))
                weatherCell("WIND", store.weather?.windMph.map { String(format: "%.1f mph", $0) } ?? "—", "From \(CoastMath.bearing(store.weather?.windDirection))")
                weatherCell("WAVES", store.marine?.waveHeightM.map { String(format: "%.1f m", $0) } ?? "—", "Sea \(store.unit.display(store.marine?.seaTemperatureC))")
            }
        }
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(store.warnings, id: \.self) { warning in
                Text(warning)
                    .font(.coastMono(.caption2))
                    .foregroundStyle(CoastTheme.muted)
            }
            Text("Tides: ADMIRALTY / UKHO · Open-Meteo / DWD")
                .font(.coastMono(.caption2))
                .foregroundStyle(CoastTheme.accent)
        }
    }

    private var tideEmptyText: String {
        switch store.tideAvailability {
        case .unavailable(let reason), .sample(let reason): return reason
        case .live: return "No upcoming tide times available"
        }
    }

    private func tempCell(_ title: String, _ value: Double?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.coastMono(.caption2, weight: .semibold))
                .foregroundStyle(CoastTheme.muted)
            Text(store.unit.display(value))
                .font(.coastMono(.title3, weight: .bold))
                .foregroundStyle(CoastTheme.temperature(value))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func weatherCell(_ title: String, _ value: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.coastMono(.caption2, weight: .semibold))
                .foregroundStyle(CoastTheme.muted)
            Text(value)
                .font(.coastMono(.headline, weight: .bold))
                .foregroundStyle(CoastTheme.foreground)
            Text(detail)
                .font(.coastMono(.caption2))
                .foregroundStyle(CoastTheme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func lightRow(_ title: String, _ value: String, color: Color) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(color)
            Spacer()
            Text(value)
                .foregroundStyle(CoastTheme.foreground)
        }
        .font(.coastMono(.footnote, weight: .semibold))
    }

    private func range(_ interval: DateInterval?) -> String {
        guard let interval else { return "—" }
        return "\(CoastFormat.clock(interval.start, zone: store.location.timeZone))–\(CoastFormat.clock(interval.end, zone: store.location.timeZone))"
    }

    private func elevationColor(_ elevation: Double) -> Color {
        if elevation >= -4 && elevation <= 6 { return CoastTheme.gold }
        if elevation >= -6 && elevation < -4 { return CoastTheme.blueHour }
        return CoastTheme.foreground
    }
}
