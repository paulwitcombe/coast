import SwiftUI

struct SpotsView: View {
    @Environment(CoastStore.self) private var store
    @State private var editing: SpotProfile?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Saved spots keep facing, tide and notes so Coast/Field can flag when those conditions line up.")
                        .font(.coastMono(.caption))
                        .foregroundStyle(CoastTheme.muted)
                    ForEach(store.preferences.spots) { spot in
                        Button { editing = spot } label: {
                            CoastCard(title: spot.name.uppercased()) {
                                Text(spot.location.label)
                                    .font(.coastMono(.footnote))
                                    .foregroundStyle(CoastTheme.muted)
                                HStack {
                                    Text(spot.facingDegrees.map { "Faces \(CoastMath.bearing($0)) \(Int($0))°" } ?? "Facing unset")
                                    Text(spot.idealTide.map { "Ideal \($0.title.lowercased())" } ?? "Tide unset")
                                }
                                .font(.coastMono(.caption, weight: .semibold))
                                .foregroundStyle(CoastTheme.sea)
                                if !spot.subject.isEmpty {
                                    Text(spot.subject)
                                        .font(.coastMono(.footnote))
                                        .foregroundStyle(CoastTheme.foreground)
                                }
                                if !spot.notes.isEmpty {
                                    Text(spot.notes)
                                        .font(.coastMono(.caption))
                                        .foregroundStyle(CoastTheme.muted)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    rulesCard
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
                    Text("SPOTS & RULES")
                        .font(.coastMono(.headline, weight: .bold))
                        .foregroundStyle(CoastTheme.sea)
                }
            }
            .sheet(item: $editing) { spot in
                SpotEditorView(spot: spot)
                    .environment(store)
            }
        }
    }

    private var rulesCard: some View {
        CoastCard(title: "CONDITIONS LINE UP") {
            Text("Turn on the things that matter to you. A window is flagged only when every enabled rule matches.")
                .font(.coastMono(.caption))
                .foregroundStyle(CoastTheme.muted)
            ForEach(store.preferences.rules) { rule in
                RuleEditorRow(rule: rule)
            }
        }
    }
}

struct RuleEditorRow: View {
    @Environment(CoastStore.self) private var store
    var rule: ConditionsRule

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: enabledBinding) {
                Text(rule.kind.title)
                    .font(.coastMono(.subheadline, weight: .semibold))
                    .foregroundStyle(CoastTheme.foreground)
            }
            .tint(CoastTheme.gold)
            if rule.enabled {
                switch rule.kind {
                case .tideState:
                    Picker("Tide", selection: tideBinding) {
                        Text("Spot ideal").tag(Optional<TideState>.none)
                        ForEach(TideState.allCases) { state in
                            Text(state.title).tag(Optional(state))
                        }
                    }
                    .pickerStyle(.menu)
                case .cloudCover:
                    stepper("Min cloud", value: cloudMinBinding, range: 0...100, suffix: "%")
                    stepper("Max cloud", value: cloudMaxBinding, range: 0...100, suffix: "%")
                case .wind:
                    stepper("Max wind", value: windBinding, range: 0...40, suffix: " mph")
                case .facingAlignment:
                    stepper("Tolerance", value: facingBinding, range: 5...60, suffix: "°")
                case .stormPhase:
                    Picker("Phase", selection: stormBinding) {
                        ForEach(StormPhase.allCases) { phase in
                            Text(phase.title).tag(phase)
                        }
                    }
                    .pickerStyle(.menu)
                case .goldenHour, .blueHour:
                    EmptyView()
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { rule.enabled },
            set: { value in
                var next = rule
                next.enabled = value
                store.updateRule(next)
            }
        )
    }

    private var tideBinding: Binding<TideState?> {
        Binding(
            get: { rule.tideState },
            set: { value in
                var next = rule
                next.tideState = value
                store.updateRule(next)
            }
        )
    }

    private var cloudMinBinding: Binding<Double> {
        Binding(get: { rule.cloudMin ?? 20 }, set: { value in
            var next = rule
            next.cloudMin = value
            store.updateRule(next)
        })
    }

    private var cloudMaxBinding: Binding<Double> {
        Binding(get: { rule.cloudMax ?? 75 }, set: { value in
            var next = rule
            next.cloudMax = value
            store.updateRule(next)
        })
    }

    private var windBinding: Binding<Double> {
        Binding(get: { rule.maxWindMph ?? 18 }, set: { value in
            var next = rule
            next.maxWindMph = value
            store.updateRule(next)
        })
    }

    private var facingBinding: Binding<Double> {
        Binding(get: { rule.facingToleranceDegrees ?? 25 }, set: { value in
            var next = rule
            next.facingToleranceDegrees = value
            store.updateRule(next)
        })
    }

    private var stormBinding: Binding<StormPhase> {
        Binding(get: { rule.stormPhase ?? .clearing }, set: { value in
            var next = rule
            next.stormPhase = value
            store.updateRule(next)
        })
    }

    private func stepper(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, suffix: String) -> some View {
        Stepper(value: value, in: range, step: 1) {
            Text("\(title) \(Int(value.wrappedValue))\(suffix)")
                .font(.coastMono(.caption))
                .foregroundStyle(CoastTheme.muted)
        }
    }
}

struct SpotEditorView: View {
    @Environment(CoastStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var spot: SpotProfile

    var body: some View {
        NavigationStack {
            Form {
                Section("Spot") {
                    TextField("Name", text: $spot.name)
                    TextField("Subject", text: $spot.subject)
                    TextField("Notes", text: $spot.notes, axis: .vertical)
                }
                Section("Facing") {
                    Text(spot.facingDegrees.map { "\(CoastMath.bearing($0)) · \(Int($0))°" } ?? "Unset")
                    Slider(value: facingBinding, in: 0...359, step: 1)
                    Text("The compass bearing the spot looks towards. Used to flag when the sun lines up.")
                        .font(.footnote)
                }
                Section("Ideal tide") {
                    Picker("Tide", selection: tideBinding) {
                        Text("Unset").tag(Optional<TideState>.none)
                        ForEach(TideState.allCases) { state in
                            Text(state.title).tag(Optional(state))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(CoastTheme.background)
            .navigationTitle(spot.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.updateSpot(spot)
                        dismiss()
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var facingBinding: Binding<Double> {
        Binding(
            get: { spot.facingDegrees ?? 180 },
            set: { spot.facingDegrees = $0 }
        )
    }

    private var tideBinding: Binding<TideState?> {
        Binding(
            get: { spot.idealTide },
            set: { spot.idealTide = $0 }
        )
    }
}
