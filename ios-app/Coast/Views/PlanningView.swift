import SwiftUI

struct PlanningView: View {
    @Environment(CoastStore.self) private var store
    @State private var showLive = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if store.isLoading && store.windows.isEmpty {
                        ProgressView("Scanning this week")
                            .tint(CoastTheme.sea)
                            .foregroundStyle(CoastTheme.foreground)
                    }
                    ForEach(groupedWindows, id: \.day) { group in
                        VStack(alignment: .leading, spacing: 10) {
                            CoastLabel(text: group.day.uppercased())
                            ForEach(group.windows) { window in
                                windowCard(window)
                            }
                        }
                    }
                    if store.windows.isEmpty && !store.isLoading {
                        CoastCard(title: "THIS WEEK") {
                            Text("No light windows matched the current rules. Adjust the conditions on the Spots tab.")
                                .font(.coastMono(.footnote))
                                .foregroundStyle(CoastTheme.foreground)
                        }
                    }
                    stormStrip
                    Text("Windows are flagged when your own rules line up. Coast/Field does not invent a condition score.")
                        .font(.coastMono(.caption2))
                        .foregroundStyle(CoastTheme.muted)
                }
                .padding(16)
                .padding(.bottom, 28)
            }
            .background(CoastTheme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(store.monochrome ? "Colour" : "B&W") { store.setMonochrome(!store.monochrome) }
                        .font(.coastMono(.caption, weight: .bold))
                }
                ToolbarItem(placement: .principal) {
                    Text("COAST/FIELD")
                        .font(.coastMono(.headline, weight: .bold))
                        .foregroundStyle(CoastTheme.sea)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(store.siteKind.liveTab) { showLive = true }
                        .font(.coastMono(.subheadline, weight: .semibold))
                        .foregroundStyle(CoastTheme.accent)
                }
            }
            .sheet(isPresented: $showLive) {
                LiveBeachView()
                    .environment(store)
            }
            .refreshable { await store.refresh() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Best windows this week")
                .font(.coastMono(.title2, weight: .bold))
                .foregroundStyle(CoastTheme.foreground)
            Text(store.location.label)
                .font(.coastMono(.footnote))
                .foregroundStyle(CoastTheme.muted)
            HStack(spacing: 12) {
                Button(store.preferences.useCurrentLocation ? "Using current location" : "Use current location") {
                    store.setUseCurrentLocation(!store.preferences.useCurrentLocation)
                }
                if store.preferences.useCurrentLocation {
                    Button("Saved spots") { store.setUseCurrentLocation(false) }
                }
            }
            .font(.coastMono(.caption, weight: .semibold))
            .foregroundStyle(CoastTheme.accent)
            if let locationMessage = store.locationMessage {
                Text(locationMessage)
                    .font(.coastMono(.caption2))
                    .foregroundStyle(CoastTheme.gold)
            }
            Text("When is worth going, from your spots and the conditions you said should line up.")
                .font(.coastMono(.caption))
                .foregroundStyle(CoastTheme.muted)
            if store.siteKind == .coastal, case .sample = store.tideAvailability {
                Text("Sample tides · add an ADMIRALTY key in Settings for live UK times")
                    .font(.coastMono(.caption))
                    .foregroundStyle(CoastTheme.gold)
            }
            if store.siteKind == .inland {
                Text("Inland spot · tide and marine sections are hidden")
                    .font(.coastMono(.caption))
                    .foregroundStyle(CoastTheme.muted)
            }
        }
    }

    private var stormStrip: some View {
        CoastCard(title: "STORM") {
            HStack {
                Text(store.storm.phase.title)
                    .font(.coastMono(.headline, weight: .bold))
                    .foregroundStyle(store.storm.phase == .quiet ? CoastTheme.foreground : CoastTheme.gold)
                Spacer()
                ExplainerButton(term: .pressure)
            }
            Text(store.storm.summary)
                .font(.coastMono(.caption))
                .foregroundStyle(CoastTheme.muted)
            HStack {
                Text(store.storm.pressureHPa.map { String(format: "%.0f hPa", $0) } ?? "—")
                Text(store.storm.pressureTrend.title)
                if let gust = store.storm.gustMph {
                    Text(String(format: "Gusts %.0f mph", gust))
                }
            }
            .font(.coastMono(.caption, weight: .semibold))
            .foregroundStyle(CoastTheme.foreground)
        }
    }

    private var groupedWindows: [(day: String, windows: [PlanningWindow])] {
        let zone = store.location.timeZone
        let grouped = Dictionary(grouping: store.windows) { CoastFormat.day($0.start, zone: zone) }
        return grouped.keys.sorted { lhs, rhs in
            (grouped[lhs]?.first?.start ?? .distantFuture) < (grouped[rhs]?.first?.start ?? .distantFuture)
        }.map { key in
            (key, grouped[key]!.sorted { $0.start < $1.start })
        }
    }

    private func windowCard(_ window: PlanningWindow) -> some View {
        CoastCard {
            HStack(alignment: .firstTextBaseline) {
                Text(window.light.title)
                    .font(.coastMono(.headline, weight: .bold))
                    .foregroundStyle(window.light == .goldenHour ? CoastTheme.gold : CoastTheme.blueHour)
                Spacer()
                Text("\(CoastFormat.clock(window.start, zone: window.spot.location.timeZone))–\(CoastFormat.clock(window.end, zone: window.spot.location.timeZone))")
                    .font(.coastMono(.subheadline, weight: .bold))
                    .foregroundStyle(CoastTheme.foreground)
            }
            Text(window.spot.name)
                .font(.coastMono(.footnote))
                .foregroundStyle(CoastTheme.muted)
            HStack(spacing: 12) {
                if let tide = window.tideState {
                    Text(tide.title)
                    Text(CoastFormat.metres(window.tideHeight))
                }
                if let azimuth = window.sunAzimuth {
                    Text("Sun \(CoastMath.bearing(azimuth))")
                }
                if let storm = window.stormPhase, storm != .quiet {
                    Text(storm.title)
                }
            }
            .font(.coastMono(.caption, weight: .semibold))
            .foregroundStyle(CoastTheme.sea)

            VStack(alignment: .leading, spacing: 4) {
                ForEach(window.checks) { check in
                    HStack {
                        Text(check.linedUp ? "●" : "○")
                            .foregroundStyle(check.linedUp ? CoastTheme.gold : CoastTheme.muted)
                        Text(check.kind.title)
                            .foregroundStyle(CoastTheme.foreground)
                        Spacer()
                        Text(check.detail)
                            .foregroundStyle(CoastTheme.muted)
                    }
                    .font(.coastMono(.caption))
                }
            }

            if window.linedUp {
                Text("Conditions line up")
                    .font(.coastMono(.caption, weight: .bold))
                    .foregroundStyle(CoastTheme.gold)
                    .padding(.top, 4)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(window.linedUp ? CoastTheme.gold.opacity(0.7) : Color.clear, lineWidth: 1.5)
        )
    }
}
